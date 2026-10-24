import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/weekly_target.dart';
import '../../../data/models/weight_record.dart';
import '../../../shared/widgets/batch_chips.dart';
import '../../../shared/widgets/date_field.dart';
import '../../more/providers/settings_provider.dart';
import '../providers/batch_provider.dart';

class AddWeightScreen extends StatefulWidget {
  const AddWeightScreen({super.key});

  @override
  State<AddWeightScreen> createState() => _AddWeightScreenState();
}

class _AddWeightScreenState extends State<AddWeightScreen> {
  /// Above this many birds, weighing one by one is too long: use the total.
  static const int _maxOneByOne = 60;

  /// A single broiler outside this range (in grams) probably means a typing
  /// mistake, for example kg typed instead of grams.
  static const double _minBirdG = 20;
  static const double _maxBirdG = 8000;

  final _formKey = GlobalKey<FormState>();
  final _count = TextEditingController();
  final _total = TextEditingController();
  final _notes = TextEditingController();

  /// One box per bird. We keep spare boxes so none is thrown away mid-typing.
  final List<TextEditingController> _weights = [];

  int? _batchId;
  DateTime _date = DateTime.now();
  bool _oneByOne = true;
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
    _total.dispose();
    _notes.dispose();
    for (final c in _weights) {
      c.dispose();
    }
    super.dispose();
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  int? get _birds {
    final n = int.tryParse(_count.text.trim());
    return (n == null || n <= 0) ? null : n;
  }

  /// Makes sure there is a weight box for every bird being weighed.
  void _syncBoxes() {
    final birds = _birds ?? 0;
    final wanted = birds > _maxOneByOne ? 0 : birds;
    while (_weights.length < wanted) {
      _weights.add(TextEditingController());
    }
    for (var i = wanted; i < _weights.length; i++) {
      _weights[i].clear();
    }
  }

  /// The combined weight of all the birds in GRAMS, or null until it can be
  /// worked out.
  double? get _sampleTotalG {
    final birds = _birds;
    if (birds == null) return null;

    if (_oneByOne) {
      if (birds > _maxOneByOne || _weights.length < birds) return null;
      var sum = 0.0;
      for (var i = 0; i < birds; i++) {
        final v = parseDecimal(_weights[i].text);
        if (v == null || v <= 0) return null;
        sum += v;
      }
      return sum;
    }

    final v = parseDecimal(_total.text);
    return (v == null || v <= 0) ? null : v;
  }

  /// The average weight of one bird in grams.
  double? get _averageG {
    final birds = _birds;
    final total = _sampleTotalG;
    if (birds == null || total == null) return null;
    return total / birds;
  }

  String? _birdValidator(String? v) {
    final n = parseDecimal(v ?? '');
    if (n == null) return 'Enter';
    if (n < _minBirdG || n > _maxBirdG) return 'Check';
    return null;
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);

    if (_batchId == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose a batch first')),
      );
      return;
    }
    if (_oneByOne && (_birds ?? 0) > _maxOneByOne) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('For more than 60 birds, use "All together".'),
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final birds = _birds;
    final totalG = _sampleTotalG;
    if (birds == null || totalG == null) return;

    setState(() => _saving = true);

    // Weights are saved in kg; the form works in grams.
    final record = WeightRecord(
      batchId: _batchId!,
      date: _date,
      birdsWeighed: birds,
      totalWeightKg: totalG / 1000,
      notes: _clean(_notes.text),
    );

    await context.read<BatchProvider>().recordWeight(record);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Weigh-in saved: average ${formatWeight(record.averageKg)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final provider = context.watch<BatchProvider>();
    final settings = context.watch<SettingsProvider>();
    final active = provider.activeBatches;
    final selected =
        provider.all.where((s) => s.batch.id == _batchId).firstOrNull;

    final birds = _birds;
    final totalG = _sampleTotalG;
    final averageG = _averageG;
    final tooMany = _oneByOne && birds != null && birds > _maxOneByOne;

    // The target for the week this weigh-in falls in
    double? targetG;
    int? targetWeek;
    if (selected != null) {
      final s = selected.batch.startDate;
      final start = DateTime(s.year, s.month, s.day);
      final day = DateTime(_date.year, _date.month, _date.day);
      final age = day.difference(start).inDays;
      if (age > 0) {
        final week = math.min((age + 6) ~/ 7, TargetProgram.weeks);
        targetWeek = week;
        targetG = settings.targets[week - 1].weightG;
      }
    }

    // Progress while typing one by one
    var filled = 0;
    var runningSum = 0.0;
    if (_oneByOne && birds != null && !tooMany) {
      for (var i = 0; i < birds && i < _weights.length; i++) {
        final v = parseDecimal(_weights[i].text);
        if (v != null && v > 0) {
          filled++;
          runningSum += v;
        }
      }
    }

    if (active.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record weight')),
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
      appBar: AppBar(title: const Text('Record weight')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BatchChips(
                  batches: active,
                  selectedId: _batchId,
                  onSelected: (b) => setState(() => _batchId = b.id),
                ),
                DateField(
                  date: _date,
                  onChanged: (d) => setState(() => _date = d),
                ),
                TextFormField(
                  controller: _count,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(_syncBoxes),
                  decoration: InputDecoration(
                    labelText: 'How many birds are you weighing?',
                    helperText: selected == null
                        ? 'Weighing more birds gives a better average'
                        : '${formatNumber(selected.liveBirds)} birds alive now. '
                            'Weighing more gives a better average.',
                    helperMaxLines: 2,
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Enter how many birds you weighed';
                    }
                    final live = selected?.liveBirds;
                    if (live != null && n > live) {
                      return 'Only $live birds are alive in this batch';
                    }
                    return null;
                  },
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<bool>(value: true, label: Text('One by one')),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('All together'),
                    ),
                  ],
                  selected: {_oneByOne},
                  onSelectionChanged: (s) => setState(() => _oneByOne = s.first),
                ),
                if (_oneByOne && birds == null)
                  Text(
                    'Type how many birds you are weighing, and a box for '
                    'each bird will appear. Weigh in grams, for example 1850.',
                    style: text.bodySmall,
                  ),
                if (tooMany)
                  Text(
                    'That is a lot of boxes. For more than $_maxOneByOne '
                    'birds, choose "All together" and type the total weight.',
                    style: text.bodySmall,
                  ),
                if (_oneByOne && birds != null && !tooMany)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = (constraints.maxWidth - 24) / 3;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (var i = 0; i < birds && i < _weights.length; i++)
                            SizedBox(
                              width: width,
                              child: TextFormField(
                                controller: _weights[i],
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: 'Bird ${i + 1}',
                                  suffixText: 'g',
                                ),
                                validator: _birdValidator,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                if (!_oneByOne)
                  TextFormField(
                    controller: _total,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: birds == null
                          ? 'Total weight of all the birds (g)'
                          : 'Total weight of the ${formatNumber(birds)} birds (g)',
                      helperText: 'In grams, for example 37500',
                    ),
                    validator: (v) {
                      final n = parseDecimal(v ?? '');
                      if (n == null || n <= 0) return 'Enter the total weight';
                      final b = birds;
                      if (b != null) {
                        final avg = n / b;
                        if (avg < _minBirdG || avg > _maxBirdG) {
                          return 'That is ${formatNumber(avg)} g per bird. '
                              'Enter the total in grams.';
                        }
                      }
                      return null;
                    },
                  ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.greenTint,
                    borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Average weight',
                              style: text.titleMedium,
                            ),
                          ),
                          Text(
                            averageG == null ? '-' : formatGrams(averageG),
                            style: AppTheme.statMetric.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      if (averageG != null && totalG != null && birds != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${formatNumber(birds)} birds · '
                            '${formatGrams(totalG)} in total',
                            style: text.bodySmall,
                          ),
                        )
                      else if (_oneByOne && filled > 0 && birds != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Weighed $filled of $birds · running average '
                            '${formatGrams(runningSum / filled)}',
                            style: text.bodySmall,
                          ),
                        ),
                      if (targetG != null && targetWeek != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              averageG == null
                                  ? 'Target for week $targetWeek: '
                                      '${formatGrams(targetG)}'
                                  : 'Target for week $targetWeek: '
                                      '${formatGrams(targetG)} '
                                      '(${averageG >= targetG ? '+' : '-'}'
                                      '${formatNumber((averageG - targetG).abs())} g)',
                              style: text.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                TextFormField(
                  controller: _notes,
                  maxLines: 2,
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
                      : const Text('Save weigh-in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}