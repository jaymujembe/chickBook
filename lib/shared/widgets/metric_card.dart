import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// A small white card with an icon, a label and one big number.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.color,
    required this.tint,
    required this.label,
    required this.value,
    this.valueColor,
    this.caption,
  });

  final IconData icon;
  final Color color; // icon colour
  final Color tint; // soft background behind the icon
  final String label;
  final String value;
  final Color? valueColor; // colour of the big number (default: dark)
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(label, style: text.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.statMetric.copyWith(color: valueColor),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(caption!, style: text.bodySmall?.copyWith(fontSize: 11)),
          ],
        ],
      ),
    );
  }
}