import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/care_schedule.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../batches/providers/batch_provider.dart';
import '../../vaccination/providers/vaccination_provider.dart';
import '../widgets/care_task_row.dart';

/// The whole 42-day plan for one batch, with today highlighted.
class CareScheduleScreen extends StatefulWidget {
  const CareScheduleScreen({super.key, required this.batchId});

  final int batchId;

  @override
  State<CareScheduleScreen> createState() => _CareScheduleScreenState();
}

class _CareScheduleScreenState extends State<CareScheduleScreen> {
  final _todayKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Scroll down to today's card once the screen is on show.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _todayKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          alignment: 0.05,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final batch = context
        .watch<BatchProvider>()
        .all
        .map((s) => s.batch)
        .where((b) => b.id == widget.batchId)
        .firstOrNull;
    final vaccines = context.watch<VaccinationProvider>();

    if (batch == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Daily plan')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final records = vaccines.forBatch(batch.id!);
    final today = CareSchedule.dayOf(batch, DateTime.now());

    final String status;
    if (today < 0) {
      status = 'Starts on ${formatDate(batch.startDate)}';
    } else if (today > CareSchedule.lastDay) {
      status = 'The 42-day plan is finished';
    } else {
      status = 'Today is day $today';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Daily plan')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primaryDark, AppColors.primary],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      batch.name,
                      style: text.titleLarge?.copyWith(color: Colors.white),
                    ),
                    Text(
                      status,
                      style: text.bodyMedium?.copyWith(color: AppColors.mint),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'From the Uyoya Broilers guide. Vaccines follow this '
                      "batch's vaccination schedule. It is only a guide, so "
                      'confirm products and doses with your supplier or vet.',
                      style: text.bodySmall?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              for (var day = 0; day <= CareSchedule.lastDay; day++)
                _DayCard(
                  key: day == today ? _todayKey : null,
                  day: day,
                  date: CareSchedule.dateOf(batch, day),
                  tasks: CareSchedule.tasksOn(
                    batch: batch,
                    date: CareSchedule.dateOf(batch, day),
                    vaccinations: records,
                  ),
                  isToday: day == today,
                  isPast: day < today,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({
    super.key,
    required this.day,
    required this.date,
    required this.tasks,
    required this.isToday,
    required this.isPast,
  });

  final int day;
  final DateTime date;
  final List<CareTask> tasks;
  final bool isToday;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isToday ? AppColors.greenTint : AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(
          color: isToday ? AppColors.primary : AppColors.border,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: Opacity(
        opacity: isPast ? 0.6 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Day $day', style: text.titleMedium),
                const SizedBox(width: 8),
                Text(formatDate(date), style: text.bodySmall),
                const Spacer(),
                if (isToday)
                  const StatusChip(
                    label: 'Today',
                    color: AppColors.primary,
                    tint: Colors.white,
                    showDot: false,
                  ),
              ],
            ),
            for (final t in tasks) CareTaskRow(task: t),
          ],
        ),
      ),
    );
  }
}