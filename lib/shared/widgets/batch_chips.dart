import 'package:flutter/material.dart';
import '../../data/models/batch.dart';
import 'pill_chip.dart';

/// "Which batch?" with one chip per batch. Used by every record form.
class BatchChips extends StatelessWidget {
  const BatchChips({
    super.key,
    required this.batches,
    required this.selectedId,
    required this.onSelected,
  });

  final List<Batch> batches;
  final int? selectedId;
  final ValueChanged<Batch> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Which batch?', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in batches)
              PillChip(
                label: b.house == null ? b.name : '${b.name} · ${b.house}',
                selected: selectedId == b.id,
                onTap: () => onSelected(b),
              ),
          ],
        ),
      ],
    );
  }
}