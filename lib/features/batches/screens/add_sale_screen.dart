import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/sale.dart';
import '../../../shared/widgets/batch_chips.dart';
import '../../../shared/widgets/date_field.dart';
import '../providers/batch_provider.dart';

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({super.key});

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _birds = TextEditingController();
  final _amount = TextEditingController();
  final _buyer = TextEditingController();
  final _notes = TextEditingController();

  int? _batchId;
  DateTime _date = DateTime.now();
  bool _byPrice = true; // true: price per bird, false: total received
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
    _birds.dispose();
    _amount.dispose();
    _buyer.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  int? get _birdCount {
    final n = int.tryParse(_birds.text.trim());
    return (n == null || n <= 0) ? null : n;
  }

  /// All the money for this sale. Null until the form has enough to work it out.
  double? get _total {
    final birds = _birdCount;
    final value = parseDecimal(_amount.text);
    if (birds == null || value == null || value <= 0) return null;
    return _byPrice ? (birds * value * 100).round() / 100 : value;
  }

  double? get _perBird {
    final birds = _birdCount;
    final total = _total;
    if (birds == null || total == null) return null;
    return total / birds;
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

    final birds = _birdCount!;
    final total = _total!;
    final sale = Sale(
      batchId: _batchId!,
      date: _date,
      birdsSold: birds,
      totalAmount: total,
      buyer: _clean(_buyer.text),
      notes: _clean(_notes.text),
    );

    await context.read<BatchProvider>().recordSale(sale);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Sale recorded: ${formatNumber(birds)} '
          '${birds == 1 ? 'bird' : 'birds'} for ${formatMoney(total)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final provider = context.watch<BatchProvider>();
    final active = provider.activeBatches;
    final selected =
        provider.all.where((s) => s.batch.id == _batchId).firstOrNull;
    final total = _total;
    final perBird = _perBird;

    if (active.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Record sale')),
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
      appBar: AppBar(title: const Text('Record sale')),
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
                  controller: _birds,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Number of birds sold',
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
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Price per bird'),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Total received'),
                    ),
                  ],
                  selected: {_byPrice},
                  onSelectionChanged: (s) => setState(() {
                    _byPrice = s.first;
                    _amount.clear();
                  }),
                ),
                TextFormField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: decimalInputFormatters,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: _byPrice
                        ? 'Price per bird (ZMW)'
                        : 'Total money received (ZMW)',
                  ),
                  validator: (v) {
                    final n = parseDecimal(v ?? '');
                    if (n == null || n <= 0) {
                      return _byPrice
                          ? 'Enter the price per bird'
                          : 'Enter the amount received';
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
                            child: Text('Total', style: text.titleMedium),
                          ),
                          Text(
                            total == null ? '-' : formatMoney(total),
                            style: AppTheme.statMetric.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      if (!_byPrice && perBird != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '= ${formatMoney(perBird)} per bird',
                            style: text.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
                TextFormField(
                  controller: _buyer,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Buyer',
                    hintText: 'Optional, e.g. name or market',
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
                      : const Text('Save sale'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}