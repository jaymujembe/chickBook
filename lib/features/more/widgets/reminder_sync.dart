import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/services/reminder_service.dart';
import '../../batches/providers/batch_provider.dart';
import '../../vaccination/providers/vaccination_provider.dart';
import '../providers/settings_provider.dart';

/// Re-plans the phone reminders whenever something that affects them changes.
class ReminderSync extends StatefulWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  State<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends State<ReminderSync> {
  Timer? _timer;
  String? _lastSignature;
  bool _askedPermission = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final batches = context.watch<BatchProvider>();
    final vaccines = context.watch<VaccinationProvider>();
    final settings = context.watch<SettingsProvider>();

    if (!batches.loading && !vaccines.loading && settings.loaded) {
      final active = batches.activeBatches;
      final records = vaccines.all;

      // Changes whenever anything that affects the reminders changes,
      // and once a day so the plan keeps looking ahead.
      final signature = [
        settings.reminderEnabled,
        settings.reminderHour,
        settings.reminderMinute,
        for (final b in active)
          '${b.id}:${b.name}:${b.startDate.toIso8601String()}',
        for (final v in records)
          '${v.id}:${v.batchId}:${v.vaccineName}:'
              '${v.scheduledDate.toIso8601String()}:${v.isDone}',
        DateTime.now().toIso8601String().substring(0, 10),
      ].join('|');

      if (signature != _lastSignature) {
        _lastSignature = signature;
        final enabled = settings.reminderEnabled;
        final hour = settings.reminderHour;
        final minute = settings.reminderMinute;

        _timer?.cancel();
        _timer = Timer(const Duration(seconds: 2), () {
          ReminderService.instance.reschedule(
            batches: active,
            vaccinations: records,
            enabled: enabled,
            hour: hour,
            minute: minute,
          );
        });
      }

      // Ask once for permission to show notifications.
      if (settings.reminderEnabled && !_askedPermission) {
        _askedPermission = true;
        ReminderService.instance.ensurePermission();
      }
    }

    return widget.child;
  }
}