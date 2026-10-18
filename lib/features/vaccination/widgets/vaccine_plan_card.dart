import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/vaccination_record.dart';

/// Shows your usual vaccines with their dates, and lets you reschedule each.
class VaccinePlanCard extends StatelessWidget {
  const VaccinePlanCard({
    super.key,
    required this.plan,
    required this.onChanged,
  });

  final VaccinePlan plan;
  final VoidCallback onChanged;

  Future<void> _reschedule(BuildContext context, int i) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: plan.dateAt(i),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    plan.reschedule(i, picked);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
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
                  color: AppColors.vaccineTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.vaccines_outlined,
                  color: AppColors.vaccine,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text('Vaccination schedule', style: text.titleMedium),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Your usual program, worked out from the arrival date. '
            'Tap Reschedule to change a date.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < plan.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(plan.nameAt(i), style: text.titleMedium),
                        Text(
                          'Day ${plan.dayAt(i)} · ${formatDate(plan.dateAt(i))}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _reschedule(context, i),
                    icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                    label: const Text('Reschedule'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}