import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense.dart';
import '../../../shared/widgets/batch_chips.dart';
import '../../../shared/widgets/date_field.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../providers/batch_provider.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');
  final _price = TextEditingController();
  final _description = TextEditingController();

  int? _batchId;
  DateTime _date = DateTime.now();
  ExpenseCategory _category = ExpenseCategory.feed;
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
    _quantity.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  /// Quantity times price each, rounded to cents. Null until both are valid.
  double? get _total {
    final q = parseDecimal(_quantity.text);
    final p = parseDecimal(_price.text);
    if (q == null || p == null || q <= 0 || p <= 0) return null;
    return (q * p * 100).round() / 100;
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

    final quantity = parseDecimal(_quantity.text)!;
    final price = parseDecimal(_price.text)!;
    final total = _total!;

    // Keep the working in the note, e.g. "3 × ZMW 599 · starter feed".
    final quantityText = quantity == quantity.roundToDouble()
        ? formatNumber(quantity)
        : quantity.toString();
    final calculation =
        quantity == 1 ? null : '$quantityText × ${formatMoney(price)}';
    final note = [calculation, _clean(_description.text)]
        .whereType<String>()
        .join(' · ');

    final expense = Expense(
      batchId: _batchId!,
      date: _date,
      category: _category,
      amount: total,
      description: note.isEmpty ? null : note,
    );

    await context.read<BatchProvider>().recordExpense(expense);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Added ${formatMoney(total)} for ${_category.label.toLowerCase()}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final active = context.watch<BatchProvider>().activeBatches;
    final total = _total;

    if (active.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add expense')),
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
      appBar: AppBar(title: const Text('Add expense')),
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('What was it for?', style: text.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in ExpenseCategory.values)
                          PillChip(
                            label: c.label,
                            selected: _category == c,
                            onTap: () => setState(() => _category = c),
                          ),
                      ],
                    ),
                  ],
                ),
                DateField(
                  date: _date,
                  onChanged: (d) => setState(() => _date = d),
                ),
                Row(
                  spacing: 12,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _quantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: decimalInputFormatters,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          hintText: 'e.g. 3 bags',
                        ),
                        validator: (v) {
                          final n = parseDecimal(v ?? '');
                          if (n == null || n <= 0) return 'Enter a quantity';
                          return null;
                        },
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _price,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: decimalInputFormatters,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Price each (ZMW)',
                        ),
                        validator: (v) {
                          final n = parseDecimal(v ?? '');
                          if (n == null || n <= 0) return 'Enter the price';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.moneyTint,
                    borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text('Total', style: text.titleMedium)),
                      Text(
                        total == null ? '-' : formatMoney(total),
                        style: AppTheme.statMetric,
                      ),
                    ],
                  ),
                ),
                TextFormField(
                  controller: _description,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Optional, e.g. starter feed',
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
                      : const Text('Save expense'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}