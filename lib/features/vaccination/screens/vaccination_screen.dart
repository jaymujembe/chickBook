import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/vaccination_record.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/date_field.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../batches/providers/batch_provider.dart';
import '../providers/vaccination_provider.dart';
import '../widgets/vaccine_plan_card.dart';
import '../../more/providers/settings_provider.dart';

/// Which day of the batch's life a date falls on (day 0 = arrival).
int _dayNumber(Batch batch, DateTime date) {
  DateTime d(DateTime x) => DateTime(x.year, x.month, x.day);
  return d(date).difference(d(batch.startDate)).inDays;
}

class VaccinationScreen extends StatefulWidget {
  const VaccinationScreen({super.key, this.batchId});

  /// Which batch to show first. If null, the newest active batch is shown.
  final int? batchId;

  @override
  State<VaccinationScreen> createState() => _VaccinationScreenState();
}

class _VaccinationScreenState extends State<VaccinationScreen> {
  int? _batchId;

  @override
  void initState() {
    super.initState();
    _batchId = widget.batchId;
  }

  Future<void> _reschedule(VaccinationRecord v) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: v.scheduledDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    await context
        .read<VaccinationProvider>()
        .update(v.copyWith(scheduledDate: picked));
  }

  Future<void> _toggleDone(VaccinationRecord v) {
    final provider = context.read<VaccinationProvider>();
    return v.isDone ? provider.markPending(v) : provider.markDone(v);
  }

  void _openEditor(Batch batch, {VaccinationRecord? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _VaccineEditor(batch: batch, existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final batchProvider = context.watch<BatchProvider>();
    final vaccines = context.watch<VaccinationProvider>();

    // Active batches, plus the one we came from (even if it is closed).
    final choices = batchProvider.all
        .map((s) => s.batch)
        .where((b) => b.isActive || b.id == widget.batchId)
        .toList();

    if (choices.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Vaccination schedule')),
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

    final batch =
        choices.where((b) => b.id == _batchId).firstOrNull ?? choices.first;
    final items = vaccines.forBatch(batch.id!);
    final doneCount = items.where((v) => v.isDone).length;
    final next = items.where((v) => !v.isDone).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Vaccination schedule')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (choices.length > 1)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final b in choices)
                        PillChip(
                          label: b.name,
                          selected: b.id == batch.id,
                          onTap: () => setState(() => _batchId = b.id),
                        ),
                    ],
                  ),
                ),
              _ProtectionBanner(
                batch: batch,
                done: doneCount,
                total: items.length,
              ),
              if (items.isEmpty)
                _NoSchedule(key: ValueKey(batch.id), batch: batch)
              else ...[
                if (next != null)
                  _NextVaccineCard(
                    record: next,
                    batch: batch,
                    onDone: () => _toggleDone(next),
                    onReschedule: () => _reschedule(next),
                  )
                else
                  const _AllDoneNote(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Vaccination program', style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Tap the circle to mark as given. Tap a row to edit.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
                Column(
                  spacing: 8,
                  children: [
                    for (final v in items)
                      _VaccineTile(
                        record: v,
                        batch: batch,
                        onToggle: () => _toggleDone(v),
                        onEdit: () => _openEditor(batch, existing: v),
                      ),
                  ],
                ),
              ],
              OutlinedButton.icon(
                onPressed: () => _openEditor(batch),
                icon: const Icon(Icons.add),
                label: const Text('Add vaccine'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProtectionBanner extends StatelessWidget {
  const _ProtectionBanner({
    required this.batch,
    required this.done,
    required this.total,
  });

  final Batch batch;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final progress = total == 0 ? 0.0 : done / total;
    final details = [
      if (batch.house != null) batch.house!,
      'Day ${batch.ageInDays}',
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      batch.name,
                      style: text.titleLarge?.copyWith(color: Colors.white),
                    ),
                    Text(
                      details,
                      style: text.bodySmall?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'PROTECTION',
                    style: text.labelSmall?.copyWith(
                      color: AppColors.mint,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '$done of $total done',
                    style: text.titleMedium?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white24,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextVaccineCard extends StatelessWidget {
  const _NextVaccineCard({
    required this.record,
    required this.batch,
    required this.onDone,
    required this.onReschedule,
  });

  final VaccinationRecord record;
  final Batch batch;
  final VoidCallback onDone;
  final VoidCallback onReschedule;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final overdue = record.status == VaccinationStatus.overdue;
    final day = _dayNumber(batch, record.scheduledDate);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'NEXT VACCINATION',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.amberDark,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              StatusChip(
                label: record.dueLabel,
                color: overdue ? AppColors.redText : AppColors.amberDark,
                tint: overdue ? AppColors.redTint : AppColors.amberTint,
                showDot: false,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(record.vaccineName, style: text.headlineSmall),
          const SizedBox(height: 2),
          Text(
            'Day $day · ${formatDate(record.scheduledDate)}',
            style: text.bodySmall,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onDone,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Mark as completed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.amber,
              foregroundColor: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onReschedule,
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('Reschedule'),
          ),
        ],
      ),
    );
  }
}

class _VaccineTile extends StatelessWidget {
  const _VaccineTile({
    required this.record,
    required this.batch,
    required this.onToggle,
    required this.onEdit,
  });

  final VaccinationRecord record;
  final Batch batch;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = record.status;
    final (icon, color, tint) = switch (status) {
      VaccinationStatus.done => (
          Icons.check_rounded,
          AppColors.primary,
          AppColors.greenTint
        ),
      VaccinationStatus.overdue => (
          Icons.priority_high_rounded,
          AppColors.redText,
          AppColors.redTint
        ),
      VaccinationStatus.dueToday => (
          Icons.hourglass_top_rounded,
          AppColors.amberDark,
          AppColors.amberTint
        ),
      VaccinationStatus.upcoming => (
          Icons.circle_outlined,
          AppColors.mutedText,
          AppColors.chipBackground
        ),
    };

    final subtitle = record.isDone
        ? 'Given ${formatDate(record.givenDate!)}'
        : '${formatShortDate(record.scheduledDate)} · ${record.dueLabel}';

    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              InkWell(
                onTap: onToggle,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                  child: Icon(icon, color: color),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.vaccineName, style: text.titleMedium),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: status == VaccinationStatus.overdue
                            ? AppColors.redText
                            : null,
                      ),
                    ),
                    if (record.notes != null)
                      Text(
                        record.notes!,
                        style: text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Day ${_dayNumber(batch, record.scheduledDate)}',
                style: text.labelSmall?.copyWith(color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSchedule extends StatefulWidget {
  const _NoSchedule({super.key, required this.batch});

  final Batch batch;

  @override
  State<_NoSchedule> createState() => _NoScheduleState();
}

class _NoScheduleState extends State<_NoSchedule> {
   late final VaccinePlan _plan = VaccinePlan(
    widget.batch.startDate,
    context.read<SettingsProvider>().vaccineProgram,
  ); 

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      spacing: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'No vaccinations are scheduled for this batch yet. '
          'Here is your usual program. Change any date, then add it.',
          style: text.bodySmall,
        ),
        VaccinePlanCard(plan: _plan, onChanged: () => setState(() {})),
        ElevatedButton(
          onPressed: () => context
              .read<VaccinationProvider>()
              .addAll(_plan.toRecords(widget.batch.id!)),
          child: const Text('Add to schedule'),
        ),
      ],
    );
  }
}

class _AllDoneNote extends StatelessWidget {
  const _AllDoneNote();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'All vaccinations are done.',
              style: text.titleMedium?.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The form in the bottom sheet for adding or editing a vaccination.
class _VaccineEditor extends StatefulWidget {
  const _VaccineEditor({required this.batch, this.existing});

  final Batch batch;
  final VaccinationRecord? existing;

  @override
  State<_VaccineEditor> createState() => _VaccineEditorState();
}

class _VaccineEditorState extends State<_VaccineEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _notes;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final v = widget.existing;
    _name = TextEditingController(text: v?.vaccineName ?? '');
    _notes = TextEditingController(text: v?.notes ?? '');
    _date = v?.scheduledDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final notes = _notes.text.trim();
    final record = VaccinationRecord(
      id: widget.existing?.id,
      batchId: widget.batch.id!,
      vaccineName: _name.text.trim(),
      scheduledDate: DateTime(_date.year, _date.month, _date.day),
      givenDate: widget.existing?.givenDate,
      notes: notes.isEmpty ? null : notes,
    );

    final provider = context.read<VaccinationProvider>();
    if (widget.existing == null) {
      await provider.add(record);
    } else {
      await provider.update(record);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing!;
    final ok = await showConfirmDialog(
      context,
      title: 'Delete ${existing.vaccineName}?',
      message: "It will be removed from this batch's schedule.",
      action: 'Delete',
    );
    if (!ok || !mounted) return;

    await context.read<VaccinationProvider>().delete(existing);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final day = _dayNumber(widget.batch, _date);
    final editing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Text(
                editing ? 'Edit vaccination' : 'Add vaccination',
                style: text.headlineSmall,
              ),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Vaccine name',
                  hintText: 'e.g. Gumboro',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter the vaccine name'
                    : null,
              ),
              DateField(
                date: _date,
                label: 'Date',
                lastDate: DateTime.now().add(const Duration(days: 365)),
                onChanged: (d) => setState(() => _date = d),
              ),
              Text(
                day >= 0
                    ? 'This is day $day of the batch.'
                    : 'This date is before the chicks arrived.',
                style: text.bodySmall,
              ),
              TextFormField(
                controller: _notes,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Optional, e.g. in drinking water',
                ),
              ),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(editing ? 'Save changes' : 'Add to schedule'),
              ),
              if (editing)
                TextButton.icon(
                  onPressed: _delete,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.redText,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete vaccination'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}