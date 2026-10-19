import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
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

    final birds = int.parse(_birds.text.trim());
    final amount = parseDecimal(_amount.text)!;
    final sale = Sale(
      batchId: _batchId!,
      date: _date,
      birdsSold: birds,
      totalAmount: amount,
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
          '${birds == 1 ? 'bird' : 'birds'} for ${formatMoney(amount)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BatchProvider>();
    final active = provider.activeBatches;
    final selected =
        provider.all.where((s) => s.batch.id == _batchId).firstOrNull;
    final birds = int.tryParse(_birds.text.trim());
    final amount = parseDecimal(_amount.text);
    final perBird = (birds != null && birds > 0 && amount != null)
        ? amount / birds
        : null;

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
                TextFormField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: decimalInputFormatters,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Total money received (ZMW)',
                    helperText: perBird == null
                        ? 'For all the birds in this sale'
                        : '= ${formatMoney(perBird)} per bird',
                  ),
                  validator: (v) {
                    final n = parseDecimal(v ?? '');
                    if (n == null || n <= 0) return 'Enter the amount received';
                    return null;
                  },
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