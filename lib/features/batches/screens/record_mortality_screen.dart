import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/mortality_record.dart';
import '../providers/batch_provider.dart';

class RecordMortalityScreen extends StatefulWidget {
  const RecordMortalityScreen({super.key});

  @override
  State<RecordMortalityScreen> createState() => _RecordMortalityScreenState();
}

class _RecordMortalityScreenState extends State<RecordMortalityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _count = TextEditingController();
  final _cause = TextEditingController();
  final _notes = TextEditingController();

  int? _batchId;
  DateTime _date = DateTime.now();
  String _kind = MortalityRecord.death;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // If there is only one active batch, choose it automatically.
    final active = context.read<BatchProvider>().activeBatches;
    if (active.length == 1) _batchId = active.first.id;
  }

  @override
  void dispose() {
    _count.dispose();
    _cause.dispose();
    _notes.dispose();
    super.dispose();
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

    final count = int.parse(_count.text.trim());
    final record = MortalityRecord(
      batchId: _batchId!,
      date: _date,
      count: count,
      kind: _kind,
      cause: _clean(_cause.text),
      notes: _clean(_notes.text),
    );

    await context.read<BatchProvider>().recordMortality(record);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Recorded $count ${count == 1 ? 'bird' : 'birds'}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final provider = context.watch<BatchProvider>();
    final active = provider.all.where((s) => s.batch.isActive).toList();
    final selected = active.where((s) => s.batch.id == _batchId).firstOrNull;

    if (active.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record mortality')),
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
      appBar: AppBar(title: const Text('Record mortality')),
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
                            setState(() => _batchId = s.batch.id),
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
                      value: MortalityRecord.death,
                      label: Text('Died'),
                    ),
                    ButtonSegment<String>(
                      value: MortalityRecord.cull,
                      label: Text('Culled'),
                    ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (s) => setState(() => _kind = s.first),
                ),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      suffixIcon: Icon(Icons.calendar_today_outlined, size: 20),
                    ),
                    child: Text(
                      formatDate(_date),
                      style: text.bodyLarge,
                    ),
                  ),
                ),
                TextFormField(
                  controller: _count,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Number of birds',
                    helperText: selected == null
                        ? null
                        : '${formatNumber(selected.liveBirds)} birds alive now',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Enter how many birds';
                    final live = selected?.liveBirds;
                    if (live != null && n > live) {
                      return 'Only $live birds are alive in this batch';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _cause,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Cause',
                    hintText: 'Optional, e.g. heat, disease, injury',
                  ),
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
                      : const Text('Save record'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}