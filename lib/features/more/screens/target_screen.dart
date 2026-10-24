import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/weekly_target.dart';
import '../providers/settings_provider.dart';

/// Where you type the weekly weight and FCR targets for your breed.
class TargetScreen extends StatefulWidget {
  const TargetScreen({super.key});

  @override
  State<TargetScreen> createState() => _TargetScreenState();
}

class _TargetScreenState extends State<TargetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _weight;
  late final List<TextEditingController> _fcr;
  bool _saving = false;

  String _weightText(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  }

  String _fcrText(double? v) => v == null ? '' : v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    final saved = context.read<SettingsProvider>().targets;
    _weight = [
      for (var i = 0; i < TargetProgram.weeks; i++)
        TextEditingController(text: _weightText(saved[i].weightG)),
    ];
    _fcr = [
      for (var i = 0; i < TargetProgram.weeks; i++)
        TextEditingController(text: _fcrText(saved[i].fcr)),
    ];
  }

  @override
  void dispose() {
    for (final c in [..._weight, ..._fcr]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(List<WeeklyTarget> targets) {
    setState(() {
      for (var i = 0; i < TargetProgram.weeks; i++) {
        _weight[i].text = _weightText(targets[i].weightG);
        _fcr[i].text = _fcrText(targets[i].fcr);
      }
    });
  }

  String? _weightValidator(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final n = parseDecimal(t);
    if (n == null || n < 20 || n > 8000) return 'Check';
    return null;
  }

  String? _fcrValidator(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final n = parseDecimal(t);
    if (n == null || n < 0.3 || n > 5) return 'Check';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);

    final targets = [
      for (var i = 0; i < TargetProgram.weeks; i++)
        WeeklyTarget(
          weightG: parseDecimal(_weight[i].text),
          fcr: parseDecimal(_fcr[i].text),
        ),
    ];
    await context.read<SettingsProvider>().setTargets(targets);
    if (!mounted) return;

    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Targets saved')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Weekly targets')),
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
                  'Type the weight and FCR you aim for at the end of each '
                  'week, from your breed\'s performance guide. They are shown '
                  'against your real weigh-ins on the Analytics tab. You can '
                  'leave a box empty.',
                  style: text.bodySmall,
                ),
                for (var i = 0; i < TargetProgram.weeks; i++)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Week ${i + 1}', style: text.titleMedium),
                                Text('day ${(i + 1) * 7}', style: text.bodySmall),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: TextFormField(
                            controller: _weight[i],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: decimalInputFormatters,
                            decoration: const InputDecoration(
                              labelText: 'Weight (g)',
                            ),
                            validator: _weightValidator,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            controller: _fcr[i],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: decimalInputFormatters,
                            decoration: const InputDecoration(
                              labelText: 'FCR',
                            ),
                            validator: _fcrValidator,
                          ),
                        ),
                      ],
                    ),
                  ),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Save targets'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _fill(TargetProgram.uyoya),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Use the Uyoya guide weights'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _fill(TargetProgram.ross308),
                  icon: const Icon(Icons.auto_fix_high_outlined),
                  label: const Text('Fill with Ross 308 targets'),
                ),
                TextButton(
                  onPressed: () => _fill(TargetProgram.none),
                  child: const Text('Clear all'),
                ),
                Text(
                  'The Ross 308 button uses rounded "as-hatched" values from '
                  'Aviagen\'s 2022 Ross 308 performance objectives. Your breed, '
                  'sex and feed can differ, so replace them with your own '
                  'guide\'s numbers.',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}