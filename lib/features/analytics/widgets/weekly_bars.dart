import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// A simple bar chart: one bar per week, a value above it and a label below.
class WeeklyBars extends StatelessWidget {
  const WeeklyBars({
    super.key,
    required this.labels,
    required this.values,
    required this.valueLabels,
    required this.color,
  });

  final List<String> labels;
  final List<double> values;
  final List<String> valueLabels;
  final Color color;

  static const double _maxBarHeight = 120;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final maxValue = values.fold<double>(0, math.max);

    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FittedBox(
                      child: Text(
                        valueLabels[i],
                        style: text.labelSmall?.copyWith(fontSize: 10),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: (values[i] <= 0 || maxValue <= 0)
                          ? 4
                          : math.max(6, _maxBarHeight * values[i] / maxValue),
                      decoration: BoxDecoration(
                        color: values[i] <= 0 ? AppColors.chipBackground : color,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i],
                      style: text.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}