import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/batch.dart';
import '../models/care_schedule.dart';
import '../models/vaccination_record.dart';

class _Reminder {
  const _Reminder(this.id, this.at, this.title, this.body);

  final int id;
  final DateTime at;
  final String title;
  final String body;
}

/// Puts the daily "what to do today" reminders on the phone as notifications.
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  static const _channelId = 'daily_plan';
  static const _channelName = 'Daily tasks';
  static const _channelDescription = 'Reminders for what to do each day';

  /// The most reminders kept scheduled at once.
  static const _maxReminders = 120;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Asks for permission to show notifications (Android 13 and newer).
  /// Returns true if notifications are allowed.
  Future<bool> ensurePermission() async {
    await init();
    final android = _android;
    if (android == null) return false;
    if (await android.areNotificationsEnabled() ?? false) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  NotificationDetails _details(String body) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(body),
      ),
    );
  }

  /// Shows a notification right now, to check that reminders work.
  Future<void> showTest() async {
    await init();
    const body = 'This is how your daily tasks will look each morning.';
    await _plugin.show(
      id: 1,
      title: 'chickBook reminders are working',
      body: body,
      notificationDetails: _details(body),
    );
  }

  /// Clears every scheduled reminder and schedules the coming days again.
  Future<void> reschedule({
    required List<Batch> batches,
    required List<VaccinationRecord> vaccinations,
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    try {
      await init();
      await _plugin.cancelAllPendingNotifications();
      if (!enabled) return;

      final now = DateTime.now();
      final reminders = <_Reminder>[];

      for (final b in batches) {
        final mine = vaccinations.where((v) => v.batchId == b.id).toList();
        for (var day = 0; day <= CareSchedule.lastDay; day++) {
          final date = CareSchedule.dateOf(b, day);
          final at = DateTime(date.year, date.month, date.day, hour, minute);
          if (!at.isAfter(now)) continue;

          final tasks = CareSchedule.tasksOn(
            batch: b,
            date: date,
            vaccinations: mine,
          ).where((t) => !t.done).toList();
          if (tasks.isEmpty) continue;

          reminders.add(
            _Reminder(
              b.id! * 100 + day,
              at,
              '${b.name} · Day $day',
              tasks.map((t) => '• ${t.title}').join('\n'),
            ),
          );
        }
      }

      reminders.sort((a, b) => a.at.compareTo(b.at));

      for (final r in reminders.take(_maxReminders)) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
          notificationDetails: _details(r.body),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }
}