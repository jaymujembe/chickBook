import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/vaccination_record.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../vaccination/providers/vaccination_provider.dart';
import '../../vaccination/screens/vaccination_screen.dart';

/// Vaccinations that are due today or late. Shown at the top of Home.
class TasksCard extends StatelessWidget {
  const TasksCard({super.key, required this.tasks, required this.batchById});

  final List<VaccinationRecord> tasks;
  final Map<int, Batch> batchById;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = tasks.take(4).toList();

    return Material(
      color: AppColors.amberTint,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.amber.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.vaccines_outlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'VACCINATIONS DUE',
                      style: text.labelSmall?.copyWith(
                        color: AppColors.amberDark,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  StatusChip(
                    label: '${tasks.length} pending',
                    color: AppColors.amberDark,
                    tint: Colors.white,
                    showDot: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            for (final t in shown)
              _TaskRow(task: t, batch: batchById[t.batchId]),
            if (tasks.length > shown.length)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 8, 8),
                child: Text(
                  '+ ${tasks.length - shown.length} more',
                  style: text.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.batch});

  final VaccinationRecord task;
  final Batch? batch;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final overdue = task.status == VaccinationStatus.overdue;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VaccinationScreen(batchId: task.batchId),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.vaccineName, style: text.titleMedium),
                  Text(
                    '${batch?.name ?? 'Batch'} · ${task.dueLabel}',
                    style: text.bodySmall?.copyWith(
                      color: overdue ? AppColors.redText : AppColors.amberDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                context.read<VaccinationProvider>().markDone(task);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${task.vaccineName} marked as done'),
                  ),
                );
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: text.labelLarge,
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}