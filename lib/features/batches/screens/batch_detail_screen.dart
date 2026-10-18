import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/feed_record.dart';
import '../../../data/models/mortality_record.dart';
import '../providers/batch_detail_provider.dart';
import '../providers/batch_provider.dart';
import '../widgets/batch_card.dart';
import '../../vaccination/screens/vaccination_screen.dart';

class BatchDetailScreen extends StatelessWidget {
  const BatchDetailScreen({super.key, required this.batchId});

  final int batchId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => BatchDetailProvider(
        batchId: batchId,
        onChanged: () {
          if (context.mounted) context.read<BatchProvider>().load();
        },
      ),
      child: _BatchDetailView(batchId: batchId),
    );
  }
}

class _BatchDetailView extends StatefulWidget {
  const _BatchDetailView({required this.batchId});

  final int batchId;

  @override
  State<_BatchDetailView> createState() => _BatchDetailViewState();
}

class _BatchDetailViewState extends State<_BatchDetailView> {
  bool _showFeed = false; // false = mortality list, true = feed list

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    bool destructive = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor:
                  destructive ? AppColors.redText : AppColors.primary,
            ),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _deleteMortality(MortalityRecord record) async {
    final ok = await _confirm(
      title: 'Delete this record?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!ok || !mounted) return;
    await context.read<BatchDetailProvider>().deleteMortality(record);
  }

  Future<void> _deleteFeed(FeedRecord record) async {
    final ok = await _confirm(
      title: 'Delete this record?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!ok || !mounted) return;
    await context.read<BatchDetailProvider>().deleteFeed(record);
  }

  Future<void> _toggleClosed(Batch batch) async {
    final closing = batch.isActive;
    final ok = await _confirm(
      title: closing ? 'Close ${batch.name}?' : 'Reopen ${batch.name}?',
      message: closing
          ? 'Use this when the flock has been harvested or sold. '
              'You can reopen it later.'
          : 'The batch will go back to your active list.',
      action: closing ? 'Close batch' : 'Reopen',
      destructive: false,
    );
    if (!ok || !mounted) return;

    final provider = context.read<BatchProvider>();
    if (closing) {
      await provider.closeBatch(batch);
    } else {
      await provider.reopenBatch(batch);
    }
  }

  Future<void> _deleteBatch(Batch batch) async {
    final ok = await _confirm(
      title: 'Delete ${batch.name}?',
      message: 'All of its records will be deleted too. '
          'This cannot be undone.',
      action: 'Delete',
    );
    if (!ok || !mounted) return;

    await context.read<BatchProvider>().deleteBatch(batch.id!);
    if (mounted) Navigator.of(context).pop();
  }

  String _subtitle(DateTime date, String? extra) =>
      extra == null ? formatDate(date) : '${formatDate(date)} · $extra';

  String _capitalize(String s) => s[0].toUpperCase() + s.substring(1);

  Widget _recordList(BatchDetailProvider detail) {
    if (detail.loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!_showFeed) {
      if (detail.mortality.isEmpty) {
        return const _EmptyNote('No mortality recorded yet.');
      }
      return Column(
        spacing: 8,
        children: [
          for (final r in detail.mortality)
            _RecordTile(
              icon: Icons.heart_broken_outlined,
              color: AppColors.mortality,
              tint: AppColors.mortalityTint,
              title: '${r.count} ${r.count == 1 ? 'bird' : 'birds'} · '
                  '${r.kind == MortalityRecord.cull ? 'Culled' : 'Died'}',
              subtitle: _subtitle(r.date, r.cause),
              onDelete: () => _deleteMortality(r),
            ),
        ],
      );
    }

    if (detail.feed.isEmpty) {
      return const _EmptyNote('No feed logged yet.');
    }
    return Column(
      spacing: 8,
      children: [
        for (final r in detail.feed)
          _RecordTile(
            icon: Icons.grain,
            color: AppColors.feed,
            tint: AppColors.feedTint,
            title: '${formatBags(r.bags)} ${r.bags == 1 ? 'bag' : 'bags'} · '
                '${_capitalize(r.feedType)}',
            subtitle: _subtitle(r.date, r.notes),
            onDelete: () => _deleteFeed(r),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final batches = context.watch<BatchProvider>();
    final detail = context.watch<BatchDetailProvider>();
    final summary =
        batches.all.where((s) => s.batch.id == widget.batchId).firstOrNull;

    // The batch was just deleted: this screen is about to close.
    if (summary == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final batch = summary.batch;

    return Scaffold(
      appBar: AppBar(title: Text(batch.name)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BatchCard(summary: summary),
              Text('Records', style: text.titleMedium),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment<bool>(
                    value: false,
                    label: Text('Mortality (${detail.mortality.length})'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text('Feed (${detail.feed.length})'),
                  ),
                ],
                selected: {_showFeed},
                onSelectionChanged: (s) =>
                    setState(() => _showFeed = s.first),
              ),
              _recordList(detail),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VaccinationScreen(batchId: batch.id),
                  ),
                ),
                icon: const Icon(Icons.vaccines_outlined),
                label: const Text('Vaccination schedule'),
              ),
              const SizedBox(height: 8),
              Text('Manage batch', style: text.titleMedium),
              OutlinedButton.icon(
                onPressed: () => _toggleClosed(batch),
                icon: Icon(batch.isActive ? Icons.flag_outlined : Icons.replay),
                label: Text(batch.isActive ? 'Close batch' : 'Reopen batch'),
              ),
              TextButton.icon(
                onPressed: () => _deleteBatch(batch),
                style: TextButton.styleFrom(foregroundColor: AppColors.redText),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete batch'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({
    required this.icon,
    required this.color,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onDelete,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                Text(
                  subtitle,
                  style: text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Delete',
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(message, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}