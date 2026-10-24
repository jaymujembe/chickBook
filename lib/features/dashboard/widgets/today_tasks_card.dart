import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/care_schedule.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../schedule/screens/care_schedule_screen.dart';
import '../../schedule/widgets/care_task_row.dart';

/// What to do today for each running batch, from the daily plan.
class TodayTasksCard extends StatelessWidget {
  const TodayTasksCard({super.key, required this.sections});

  final List<TodaySection> sections;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final remaining = sections.fold<int>(
      0,
      (n, s) => n + s.tasks.where((t) => !t.done).length,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.greenTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.checklist_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "TODAY'S TASKS",
                  style: text.labelSmall?.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              StatusChip(
                label: remaining == 0 ? 'All done' : '$remaining to do',
                color: AppColors.primary,
                tint: AppColors.greenTint,
                showDot: false,
              ),
            ],
          ),
          for (final s in sections) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.batch.name} · Day ${s.day}',
                    style: text.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CareScheduleScreen(batchId: s.batch.id!),
                    ),
                  ),
                  child: const Text('Full plan'),
                ),
              ],
            ),
            for (final t in s.tasks) CareTaskRow(task: t),
          ],
        ],
      ),
    );
  }
}