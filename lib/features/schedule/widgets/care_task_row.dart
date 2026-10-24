import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/care_schedule.dart';

/// One job in the daily plan: an icon, what to do, and a short hint.
class CareTaskRow extends StatelessWidget {
  const CareTaskRow({super.key, required this.task});

  final CareTask task;

  (IconData, Color, Color) _style() => switch (task.kind) {
        CareKind.arrival => (
            Icons.egg_alt_outlined,
            AppColors.primary,
            AppColors.greenTint
          ),
        CareKind.vitamin => (
            Icons.water_drop_outlined,
            AppColors.emerald,
            AppColors.greenTint
          ),
        CareKind.vaccine => (
            Icons.vaccines_outlined,
            AppColors.vaccine,
            AppColors.vaccineTint
          ),
        CareKind.feed => (
            Icons.grain,
            AppColors.amberDark,
            AppColors.amberTint
          ),
        CareKind.weigh => (
            Icons.scale_outlined,
            AppColors.slateText,
            AppColors.chipBackground
          ),
        CareKind.booster => (
            Icons.bolt,
            AppColors.primary,
            AppColors.greenTint
          ),
        CareKind.water => (
            Icons.local_drink_outlined,
            AppColors.mutedText,
            AppColors.chipBackground
          ),
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (icon, color, tint) = _style();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    decoration:
                        task.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (task.detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(task.detail!, style: text.bodySmall),
                  ),
              ],
            ),
          ),
          if (task.done)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(
                Icons.check_circle,
                color: AppColors.primary,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}