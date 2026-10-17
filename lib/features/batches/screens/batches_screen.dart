import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/batch_provider.dart';
import '../widgets/batch_card.dart';
import 'add_batch_screen.dart';
import '../../../shared/widgets/pill_chip.dart';
import 'batch_detail_screen.dart';

class BatchesScreen extends StatelessWidget {
  const BatchesScreen({super.key});

  void _openAddBatch(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const AddBatchScreen()));
  }

    void _openDetails(BuildContext context, int batchId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BatchDetailScreen(batchId: batchId),
      ),
    );
  }

   Widget _filterChip(
    BuildContext context,
    BatchProvider provider,
    String label,
    BatchFilter value,
  ) {
    return PillChip(
      label: label,
      selected: provider.filter == value,
      onTap: () => provider.setFilter(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BatchProvider>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FLOCK INVENTORY',
                          style: text.labelSmall?.copyWith(
                            color: AppColors.primary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text('Batches', style: text.headlineMedium),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _openAddBatch(context),
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('New Batch'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _filterChip(
                    context,
                    provider,
                    'All ${provider.all.length}',
                    BatchFilter.all,
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    context,
                    provider,
                    'Active ${provider.activeCount}',
                    BatchFilter.active,
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    context,
                    provider,
                    'Completed ${provider.completedCount}',
                    BatchFilter.completed,
                  ),
                ],
              ),
            ),
            Expanded(child: _buildList(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BatchProvider provider) {
    if (provider.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final batches = provider.visible;
    if (batches.isEmpty) {
      return _EmptyState(noBatchesAtAll: provider.all.isEmpty);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      itemCount: batches.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, i) {
        final summary = batches[i];
        return Stack(
          children: [
            BatchCard(summary: summary),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openDetails(context, summary.batch.id!),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.noBatchesAtAll});

  final bool noBatchesAtAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.greenTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.egg_alt_outlined,
                size: 36,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              noBatchesAtAll ? 'No batches yet' : 'Nothing in this list',
              style: text.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              noBatchesAtAll
                  ? 'Tap New Batch to add your first flock.'
                  : 'Try another filter above.',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
