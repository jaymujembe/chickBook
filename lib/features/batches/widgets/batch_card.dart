import '../../../data/models/batch_summary.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../shared/widgets/status_chip.dart';

class BatchCard extends StatelessWidget {
  const BatchCard({super.key, required this.summary});

  final BatchSummary summary;

  @override
  Widget build(BuildContext context) {
    final batch = summary.batch;
    final text = Theme.of(context).textTheme;
    final active = batch.isActive;
    final details = [
      if (batch.house != null) batch.house!,
      if (batch.breed != null) batch.breed!,
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color:
                      active ? AppColors.greenTint : AppColors.chipBackground,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  active ? Icons.egg_alt_outlined : Icons.check_circle_outline,
                  color: active ? AppColors.primary : AppColors.mutedText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(batch.name, style: text.titleLarge),
                        StatusChip(
                          label: active ? 'Active' : 'Completed',
                          color:
                              active ? AppColors.primary : AppColors.slateText,
                          tint: active
                              ? AppColors.greenTint
                              : AppColors.chipBackground,
                          showDot: active,
                        ),
                      ],
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(details, style: text.bodySmall),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      'Arrived ${formatDate(batch.startDate)}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              if (active) ...[
                const SizedBox(width: 8),
                _AgeBadge(days: batch.ageInDays),
              ],
            ],
          ),
          const SizedBox(height: 16),
          _StatsPanel(summary: summary),
          const SizedBox(height: 16),
          if (active)
            _CycleProgress(batch: batch)
          else
            _CompletedFooter(batch: batch),
        ],
      ),
    );
  }
}

class _AgeBadge extends StatelessWidget {
  const _AgeBadge({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'AGE',
            style: text.labelSmall?.copyWith(
              color: Colors.white70,
              fontSize: 9,
              letterSpacing: 0.8,
            ),
          ),
          Text(
            'Day $days',
            style: text.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.summary});

  final BatchSummary summary;

  @override
  Widget build(BuildContext context) {
    final batch = summary.batch;
    final hasLosses = summary.mortality > 0;
    final weight = summary.latestWeightKg;
    final weightDay = summary.weightAgeDays;
    final fcr = summary.fcr;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _Stat(
                label: 'Live',
                value: formatNumber(summary.liveBirds),
                caption: '${formatNumber(batch.initialCount)} placed',
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _Stat(
                label: 'Mortality',
                value: formatNumber(summary.mortality),
                valueColor: hasLosses ? AppColors.redText : null,
                caption: '${summary.mortalityPercent.toStringAsFixed(1)}%',
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _Stat(
                label: 'Avg weight',
                value: weight == null ? '-' : formatWeight(weight),
                caption: weightDay == null ? 'no weigh-in' : 'day $weightDay',
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _Stat(
                label: 'FCR',
                value: fcr == null ? '-' : fcr.toStringAsFixed(2),
                caption: 'estimate',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.caption,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? caption;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: text.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 2),
          Text(
            caption!,
            style: text.bodySmall?.copyWith(
              fontSize: 11,
              color: valueColor ?? AppColors.mutedText,
            ),
          ),
        ],
      ],
    );
  }
}

class _CycleProgress extends StatelessWidget {
  const _CycleProgress({required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final percent = (batch.cycleProgress * 100).round();
    final left = batch.daysToHarvest;
    final harvestLabel = left == 0
        ? 'Ready to harvest'
        : left == 1
            ? '1 day to harvest'
            : '$left days to harvest';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text.rich(
                TextSpan(
                  style: text.bodySmall,
                  children: [
                    const TextSpan(text: 'Cycle progress: '),
                    TextSpan(
                      text: '$percent%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    TextSpan(
                      text: ' (Day ${batch.ageInDays} / ${Batch.cycleDays})',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.greenTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                harvestLabel,
                style: text.labelSmall?.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: batch.cycleProgress,
            minHeight: 8,
            backgroundColor: AppColors.chipBackground,
            color: AppColors.emerald,
          ),
        ),
      ],
    );
  }
}

class _CompletedFooter extends StatelessWidget {
  const _CompletedFooter({required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline,
          size: 16,
          color: AppColors.mutedText,
        ),
        const SizedBox(width: 6),
        Text(
          'Completed in ${batch.ageInDays} days',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}