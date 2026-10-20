import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/vaccination_record.dart';
import '../providers/settings_provider.dart';

/// One line in the editor: a vaccine name and the day it is given.
class _StepRow {
  _StepRow({String name = '', String day = ''})
      : name = TextEditingController(text: name),
        day = TextEditingController(text: day);

  final TextEditingController name;
  final TextEditingController day;

  void dispose() {
    name.dispose();
    day.dispose();
  }
}

class VaccineProgramScreen extends StatefulWidget {
  const VaccineProgramScreen({super.key});

  @override
  State<VaccineProgramScreen> createState() => _VaccineProgramScreenState();
}

class _VaccineProgramScreenState extends State<VaccineProgramScreen> {
  final _formKey = GlobalKey<FormState>();
  late List<_StepRow> _rows;
  final List<_StepRow> _removed = []; // disposed when the screen closes
  bool _saving = false;

  List<_StepRow> _rowsFrom(List<VaccineStep> steps) => [
        for (final s in steps) _StepRow(name: s.name, day: '${s.day}'),
      ];

  @override
  void initState() {
    super.initState();
    _rows = _rowsFrom(context.read<SettingsProvider>().vaccineProgram);
  }

  @override
  void dispose() {
    for (final r in [..._rows, ..._removed]) {
      r.dispose();
    }
    super.dispose();
  }

  void _addRow() => setState(() => _rows.add(_StepRow()));

  void _removeRow(_StepRow row) {
    setState(() {
      _rows.remove(row);
      _removed.add(row);
    });
  }

  void _reset() {
    setState(() {
      _removed.addAll(_rows);
      _rows = _rowsFrom(VaccineProgram.defaults);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);

    final steps = [
      for (final r in _rows)
        VaccineStep(r.name.text.trim(), int.parse(r.day.text.trim())),
    ];
    await context.read<SettingsProvider>().setVaccineProgram(steps);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Vaccination program saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final defaultsText = VaccineProgram.defaults
        .map((s) => '${s.name} day ${s.day}')
        .join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('Vaccination program')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Every new batch starts with these vaccines. Day 0 is the '
                  'day the chicks arrive. Changing this does not touch '
                  'batches you already have, and you can still edit each '
                  "batch's schedule on its own.",
                  style: text.bodySmall,
                ),
                for (final row in _rows)
                  _StepRowCard(
                    key: ObjectKey(row),
                    row: row,
                    onDelete: () => _removeRow(row),
                  ),
                if (_rows.isEmpty)
                  Text(
                    'No vaccines yet. New batches will start with no '
                    'vaccination schedule.',
                    style: text.bodySmall,
                  ),
                OutlinedButton.icon(
                  onPressed: _addRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add vaccine'),
                ),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Save program'),
                ),
                TextButton(
                  onPressed: _reset,
                  child: Text(
                    'Reset to default ($defaultsText)',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepRowCard extends StatelessWidget {
  const _StepRowCard({super.key, required this.row, required this.onDelete});

  final _StepRow row;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: TextFormField(
              controller: row.name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Vaccine',
                hintText: 'e.g. Gumboro',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: row.day,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Day'),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null || n > 120) return '0-120';
                return null;
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: IconButton(
              onPressed: onDelete,
              tooltip: 'Remove',
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}