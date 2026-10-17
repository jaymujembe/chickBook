import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/feed_record.dart';
import '../providers/batch_provider.dart';

class LogFeedScreen extends StatefulWidget {
  const LogFeedScreen({super.key});

  @override
  State<LogFeedScreen> createState() => _LogFeedScreenState();
}

class _LogFeedScreenState extends State<LogFeedScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bags = TextEditingController();
  final _notes = TextEditingController();

  int? _batchId;
  DateTime _date = DateTime.now();
  String _feedType = FeedRecord.starter;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // If there is only one active batch, choose it automatically.
    final active = context.read<BatchProvider>().activeBatches;
    if (active.length == 1) _selectBatch(active.first);
  }

  @override
  void dispose() {
    _bags.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Picks the batch and suggests the feed type for its age.
  void _selectBatch(Batch batch) {
    _batchId = batch.id;
    _feedType = FeedRecord.suggestedType(batch.ageInDays);
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);

    if (_batchId == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose a batch first')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final bags = double.parse(_bags.text.trim());
    final record = FeedRecord(
      batchId: _batchId!,
      date: _date,
      feedType: _feedType,
      quantityKg: bags * FeedRecord.bagKg,
      notes: _clean(_notes.text),
    );

    await context.read<BatchProvider>().recordFeed(record);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Logged ${formatBags(bags)} ${bags == 1 ? 'bag' : 'bags'} '
          'of $_feedType feed',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final provider = context.watch<BatchProvider>();
    final active = provider.all.where((s) => s.batch.isActive).toList();
    final bagsValue = double.tryParse(_bags.text.trim());

    if (active.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Log feed')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'You need an active batch first.\nAdd one on the Batches tab.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Log feed')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Which batch?', style: text.labelMedium),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in active)
                      ChoiceChip(
                        label: Text(
                          s.batch.house == null
                              ? s.batch.name
                              : '${s.batch.name} · ${s.batch.house}',
                        ),
                        selected: _batchId == s.batch.id,
                        showCheckmark: false,
                        onSelected: (_) =>
                            setState(() => _selectBatch(s.batch)),
                        shape: const StadiumBorder(),
                        backgroundColor: Colors.white,
                        selectedColor: AppColors.primary,
                        side: BorderSide(
                          color: _batchId == s.batch.id
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                        labelStyle: text.labelMedium?.copyWith(
                          color: _batchId == s.batch.id
                              ? Colors.white
                              : AppColors.slateText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<String>(
                      value: FeedRecord.starter,
                      label: Text('Starter'),
                    ),
                    ButtonSegment<String>(
                      value: FeedRecord.grower,
                      label: Text('Grower'),
                    ),
                    ButtonSegment<String>(
                      value: FeedRecord.finisher,
                      label: Text('Finisher'),
                    ),
                  ],
                  selected: {_feedType},
                  onSelectionChanged: (s) =>
                      setState(() => _feedType = s.first),
                ),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      suffixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                    ),
                    child: Text(formatDate(_date), style: text.bodyLarge),
                  ),
                ),
                TextFormField(
                  controller: _bags,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Bags of feed',
                    helperText: bagsValue == null
                        ? '1 bag = ${FeedRecord.bagKg.round()} kg'
                        : '= ${formatNumber(bagsValue * FeedRecord.bagKg)} kg',
                  ),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Enter how many bags';
                    return null;
                  },
                ),
                TextFormField(
                  controller: _notes,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Optional',
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save feed'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}