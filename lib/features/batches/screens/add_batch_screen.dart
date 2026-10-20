import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../shared/widgets/date_field.dart';
import '../../vaccination/providers/vaccination_provider.dart';
import '../../vaccination/widgets/vaccine_plan_card.dart';
import '../../../data/models/vaccination_record.dart';
import '../providers/batch_provider.dart';
import '../../more/providers/settings_provider.dart';

class AddBatchScreen extends StatefulWidget {
  const AddBatchScreen({super.key});

  @override
  State<AddBatchScreen> createState() => _AddBatchScreenState();
}

class _AddBatchScreenState extends State<AddBatchScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  final _house = TextEditingController();
  final _breed = TextEditingController();
  final _supplier = TextEditingController();
  final _count = TextEditingController();
  final _cost = TextEditingController();
  final _notes = TextEditingController();

  DateTime _startDate = DateTime.now();
  late final VaccinePlan _plan;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Suggest the next batch number, e.g. "Batch #003"
    final next = context.read<BatchProvider>().all.length + 1;
    _name = TextEditingController(
      text: 'Batch #${next.toString().padLeft(3, '0')}',
    );
    _plan = VaccinePlan(
      _startDate,
      context.read<SettingsProvider>().vaccineProgram,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _house.dispose();
    _breed.dispose();
    _supplier.dispose();
    _count.dispose();
    _cost.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _clean(String text) {
    final t = text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final batch = Batch(
      name: _name.text.trim(),
      house: _clean(_house.text),
      breed: _clean(_breed.text),
      supplier: _clean(_supplier.text),
      startDate: _startDate,
      initialCount: int.parse(_count.text.trim()),
      costPerChick: parseDecimal(_cost.text) ?? 0,
      notes: _clean(_notes.text),
      createdAt: DateTime.now(),
    );

    final batchId = await context.read<BatchProvider>().addBatch(batch);
    if (!mounted) return;

    // Save the vaccination dates exactly as shown on this screen.
    await context.read<VaccinationProvider>().addAll(_plan.toRecords(batchId));
    if (!mounted) return;

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New batch')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Batch name'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter a name'
                      : null,
                ),
                TextFormField(
                  controller: _house,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'House',
                    hintText: 'e.g. House 1',
                  ),
                ),
                TextFormField(
                  controller: _breed,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Breed',
                    hintText: 'e.g. Ross 308',
                  ),
                ),
                TextFormField(
                  controller: _supplier,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Chick supplier',
                    hintText: 'Optional',
                  ),
                ),
                DateField(
                  date: _startDate,
                  label: 'Arrival date (day the chicks arrived)',
                  lastDate: DateTime.now().add(const Duration(days: 30)),
                  onChanged: (d) => setState(() {
                    _startDate = d;
                    _plan.setStartDate(d);
                  }),
                ),
                TextFormField(
                  controller: _count,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Number of chicks placed',
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) {
                      return 'Enter how many chicks arrived';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _cost,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: decimalInputFormatters,
                  decoration: const InputDecoration(
                    labelText: 'Price per chick (ZMW)',
                    hintText: 'Optional, e.g. 18.50',
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    final n = parseDecimal(t);
                    if (n == null || n < 0) return 'Enter a valid amount';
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
                VaccinePlanCard(
                  plan: _plan,
                  onChanged: () => setState(() {}),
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
                      : const Text('Save batch'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}