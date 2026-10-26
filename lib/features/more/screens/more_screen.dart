import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/services/backup_service.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../batches/providers/batch_provider.dart';
import '../../vaccination/providers/vaccination_provider.dart';
import '../providers/settings_provider.dart';
import '../../../data/models/vaccination_record.dart';
import 'vaccine_program_screen.dart';
import '../../../data/models/weekly_target.dart';
import 'target_screen.dart';
import '../../../data/services/reminder_service.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  final _backup = BackupService();
  bool _busy = false;

  void _editProfile() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => const _ProfileEditor(),
    );
  }

  Future<void> _backUp() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final path = await _backup.createBackupFile();
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          subject: 'chickBook backup',
          text: 'My chickBook backup. Keep this file safe.',
        ),
      );
      if (!mounted) return;
      if (result.status != ShareResultStatus.dismissed) {
        await context.read<SettingsProvider>().setLastBackup(DateTime.now());
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not make the backup. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showConfirmDialog(
      context,
      title: 'Restore from a backup?',
      message: 'This replaces ALL the records on this phone with the ones '
          'in the backup file. This cannot be undone.',
      action: 'Choose file',
    );
    if (!ok || !mounted) return;

    final picked = await FilePicker.pickFile();
    if (picked == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final bytes = await picked.readAsBytes();
      await _backup.restore(bytes);
      if (!mounted) return;

      await context.read<BatchProvider>().load();
      if (!mounted) return;
      await context.read<VaccinationProvider>().load();
      if (!mounted) return;
      await context.read<SettingsProvider>().load();

      messenger.showSnackBar(
        const SnackBar(content: Text('Backup restored')),
      );
    } on BackupException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not restore that file.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SETTINGS',
                    style: text.labelSmall?.copyWith(
                      color: AppColors.primary,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text('More', style: text.headlineMedium),
                ],
              ),
              _ProfileCard(
                name: settings.userName,
                farm: settings.farmName,
                onEdit: _editProfile,
              ),
              _BackupCard(
                lastBackup: settings.lastBackup,
                busy: _busy,
                onBackUp: _backUp,
                onRestore: _restore,
              ),
              _ProgramCard(steps: settings.vaccineProgram),
              _TargetCard(targets: settings.targets),
              const _ReminderCard(),
              const _AboutCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.farm,
    required this.onEdit,
  });

  final String? name;
  final String? farm;
  final VoidCallback onEdit;

  String get _initials {
    final source = (name ?? farm ?? '').trim();
    if (source.isEmpty) return '';
    final parts = source.split(RegExp(r'\s+'));
    final first = parts.first[0];
    final second = parts.length > 1 ? parts[1][0] : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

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
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary,
                child: _initials.isEmpty
                    ? const Icon(Icons.person_outline, color: Colors.white)
                    : Text(
                        _initials,
                        style: text.titleLarge?.copyWith(color: Colors.white),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name ?? 'Add your name', style: text.titleLarge),
                    Text(farm ?? 'Add your farm name', style: text.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.edit_outlined, color: AppColors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.lastBackup,
    required this.busy,
    required this.onBackUp,
    required this.onRestore,
  });

  final DateTime? lastBackup;
  final bool busy;
  final VoidCallback onBackUp;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final last = lastBackup;
    final stale = last == null || DateTime.now().difference(last).inDays > 7;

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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.vaccineTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.backup_outlined,
                  color: AppColors.vaccine,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text('Data backup', style: text.titleMedium)),
              StatusChip(
                label: last == null
                    ? 'Never backed up'
                    : 'Last: ${formatDate(last)}',
                color: stale ? AppColors.amberDark : AppColors.primary,
                tint: stale ? AppColors.amberTint : AppColors.greenTint,
                showDot: false,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your records are stored only on this phone. If it is lost or '
            'broken, they are gone. Back up often and send the file to '
            'yourself on WhatsApp, Google Drive or email.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: busy ? null : onBackUp,
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.share_outlined),
            label: const Text('Back up now'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : onRestore,
            icon: const Icon(Icons.restore),
            label: const Text('Restore from backup'),
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.chipBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.info_outline,
              color: AppColors.mutedText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About chickBook', style: text.titleMedium),
                Text(
                  'Version 1.0.0 · your records stay on this phone',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The form in the bottom sheet for your name and farm name.
class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor();

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late final TextEditingController _name;
  late final TextEditingController _farm;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _name = TextEditingController(text: settings.userName ?? '');
    _farm = TextEditingController(text: settings.farmName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _farm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await context.read<SettingsProvider>().setProfile(
          name: _name.text,
          farmName: _farm.text,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Text('Your profile', style: text.headlineSmall),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Your name',
                hintText: 'e.g. Jay',
              ),
            ),
            TextField(
              controller: _farm,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Farm name',
                hintText: 'Optional',
              ),
            ),
            ElevatedButton(onPressed: _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({required this.steps});

  final List<VaccineStep> steps;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.vaccineTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.vaccines_outlined,
                  color: AppColors.vaccine,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Vaccination program', style: text.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Added to every new batch. You can still change each batch on '
            'its own.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          if (steps.isEmpty)
            Text('No vaccines set up yet.', style: text.bodySmall)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in steps)
                  StatusChip(
                    label: '${s.name} · day ${s.day}',
                    color: AppColors.vaccine,
                    tint: AppColors.vaccineTint,
                    showDot: false,
                  ),
              ],
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const VaccineProgramScreen(),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit program'),
          ),
        ],
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.targets});

  final List<WeeklyTarget> targets;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final lastIndex = targets.lastIndexWhere((t) => !t.isEmpty);

    String summary = 'No targets set yet.';
    if (lastIndex >= 0) {
      final t = targets[lastIndex];
      final parts = [
        if (t.weightG != null) '${formatNumber(t.weightG!)} g',
        if (t.fcr != null) 'FCR ${t.fcr!.toStringAsFixed(2)}',
      ];
      summary = 'Week ${lastIndex + 1}: ${parts.join(' · ')}';
    }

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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.amberTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.flag_outlined,
                  color: AppColors.amberDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Weekly targets', style: text.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Your breed\'s weight and FCR targets, compared with your real '
            'weigh-ins on the Analytics tab.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(summary, style: text.titleMedium),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TargetScreen()),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit targets'),
          ),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard();

  Future<void> _pickTime(
    BuildContext context,
    SettingsProvider settings,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: settings.reminderHour,
        minute: settings.reminderMinute,
      ),
    );
    if (picked != null) {
      await settings.setReminderTime(picked.hour, picked.minute);
    }
  }

  Future<void> _sendTest(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final allowed = await ReminderService.instance.ensurePermission();
    if (!allowed) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are blocked. Allow them for chickBook in your '
            'phone settings.',
          ),
        ),
      );
      return;
    }
    await ReminderService.instance.showTest();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final settings = context.watch<SettingsProvider>();
    final time = TimeOfDay(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    ).format(context);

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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.greenTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text('Daily reminders', style: text.titleMedium)),
              Switch(
                value: settings.reminderEnabled,
                onChanged: (on) async {
                  await settings.setReminderEnabled(on);
                  if (on) await ReminderService.instance.ensurePermission();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Each morning you get a notification with what to do that day '
            'for every running batch, from the daily plan.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text('Remind me at', style: text.bodyMedium)),
              TextButton(
                onPressed: settings.reminderEnabled
                    ? () => _pickTime(context, settings)
                    : null,
                child: Text(time),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: () => _sendTest(context),
            icon: const Icon(Icons.notifications_outlined),
            label: const Text('Send a test reminder'),
          ),
          const SizedBox(height: 12),
          Text(
            'On Samsung and some other phones, open Settings > Apps > '
            'chickBook > Battery and choose "Unrestricted". Otherwise the '
            'phone may delay or skip reminders.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}