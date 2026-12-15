import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/adaptive_pickers.dart';
import '../../../core/widgets/dialogs.dart';
import '../application/time_providers.dart';
import '../domain/time_entry.dart';
import 'duration_format.dart';

/// Ráfordított idő rögzítése a feladathoz: telefonon alsó lap, széles
/// képernyőn párbeszédablak. Igazzal tér vissza, ha mentett.
Future<bool> showLogTimeSheet(BuildContext context, String taskId) async =>
    await showAdaptiveForm<bool>(
      context,
      builder: (_) => _LogTimeForm(taskId: taskId),
    ) ??
    false;

class _LogTimeForm extends ConsumerStatefulWidget {
  const _LogTimeForm({required this.taskId});

  final String taskId;

  @override
  ConsumerState<_LogTimeForm> createState() => _LogTimeFormState();
}

class _LogTimeFormState extends ConsumerState<_LogTimeForm> {
  final _duration = TextEditingController();
  final _note = TextEditingController();
  DateTime _day = AppDates.startOfDay(DateTime.now());
  bool _invalid = false;

  /// Gyors választás percben.
  static const _presets = [15, 30, 60, 120];

  @override
  void dispose() {
    _duration.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showAdaptiveDatePicker(
      context,
      initialDate: _day,
      firstDate: DateTime(now.year - 5),
      lastDate: AppDates.startOfDay(now),
    );
    if (picked != null) setState(() => _day = AppDates.startOfDay(picked));
  }

  void _save() {
    final minutes = TimeDurations.parse(_duration.text);
    if (minutes == null) {
      setState(() => _invalid = true);
      return;
    }
    // Hálózat nélkül is azonnal bezárul; a szinkron a háttérben fut.
    unawaited(
      ref
          .read(timeEntriesRepositoryProvider)
          .add(widget.taskId, minutes: minutes, day: _day, note: _note.text),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdaptiveForm(
      title: Text(l10n.timeLogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('timeDurationField'),
              controller: _duration,
              autofocus: true,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                labelText: l10n.timeDuration,
                hintText: l10n.timeDurationHint,
                prefixIcon: const Icon(Icons.timer_outlined),
                errorText: _invalid ? l10n.timeDurationInvalid : null,
              ),
              onChanged: (_) {
                if (_invalid) setState(() => _invalid = false);
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _presets)
                  ActionChip(
                    key: Key('timePreset-$m'),
                    label: Text(formatMinutes(l10n, m)),
                    onPressed: () => setState(() {
                      _duration.text = formatMinutes(l10n, m);
                      _invalid = false;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  l10n.timeDay,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(width: 12),
                ActionChip(
                  key: const Key('timeDay'),
                  avatar: const Icon(Icons.event_outlined, size: 18),
                  label: Text(AppDates.friendly(_day, l10n)),
                  onPressed: () => unawaited(_pickDay()),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('timeNoteField'),
              controller: _note,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.timeNote),
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('timeSave'),
          onPressed: _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
