import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/reminder.dart';

/// Az emlékeztető szöveges leírása (pl. „15 perccel előtte”).
abstract final class ReminderText {
  static String describe(Reminder? r, AppLocalizations l10n) {
    if (r == null) return l10n.reminderNone;
    final m = r.minutesBefore;
    if (m == 0) return l10n.reminderAtTime;
    if (m % (24 * 60) == 0) return l10n.reminderDaysBefore(m ~/ (24 * 60));
    if (m % 60 == 0) return l10n.reminderHoursBefore(m ~/ 60);
    return l10n.reminderMinutesBefore(m);
  }
}

/// Emlékeztető választó chip: előre megadott időközök vagy egyéni érték
/// (N perccel / órával / nappal előtte). Csak határidővel együtt használható.
class ReminderPicker extends StatelessWidget {
  const ReminderPicker({
    super.key,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final Reminder? value;
  final bool enabled;
  final ValueChanged<Reminder?> onChanged;

  static const _custom = -1;
  static const _none = -2;

  Future<void> _pick(BuildContext context, int choice) async {
    if (choice == _none) return onChanged(null);
    if (choice != _custom) return onChanged(Reminder(choice));
    final custom = await showDialog<Reminder>(
      context: context,
      builder: (_) => _CustomReminderDialog(initial: value),
    );
    if (custom != null) onChanged(custom);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<int>(
      key: const Key('reminderPicker'),
      enabled: enabled,
      tooltip: enabled ? l10n.reminderTitle : l10n.reminderNeedsDue,
      onSelected: (c) => _pick(context, c),
      itemBuilder: (_) => [
        PopupMenuItem(value: _none, child: Text(l10n.reminderNone)),
        for (final m in Reminder.presets)
          PopupMenuItem(
            value: m,
            child: Text(ReminderText.describe(Reminder(m), l10n)),
          ),
        PopupMenuItem(value: _custom, child: Text(l10n.reminderCustom)),
      ],
      child: IgnorePointer(
        child: InputChip(
          avatar: Icon(
            value == null
                ? Icons.notifications_off_outlined
                : Icons.notifications_active_outlined,
            size: 18,
            color: AppTheme.chipForeground(context, enabled && value != null),
          ),
          labelStyle: TextStyle(
            color: AppTheme.chipForeground(context, enabled && value != null),
          ),
          label: Text(
            enabled
                ? ReminderText.describe(value, l10n)
                : l10n.reminderNeedsDue,
          ),
          selected: enabled && value != null,
          showCheckmark: false,
          isEnabled: enabled,
          onPressed: () {},
        ),
      ),
    );
  }
}

enum _Unit { minutes, hours, days }

class _CustomReminderDialog extends StatefulWidget {
  const _CustomReminderDialog({required this.initial});

  final Reminder? initial;

  @override
  State<_CustomReminderDialog> createState() => _CustomReminderDialogState();
}

class _CustomReminderDialogState extends State<_CustomReminderDialog> {
  late _Unit _unit;
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    final m = widget.initial?.minutesBefore ?? 30;
    if (m > 0 && m % (24 * 60) == 0) {
      _unit = _Unit.days;
      _amount = TextEditingController(text: '${m ~/ (24 * 60)}');
    } else if (m > 0 && m % 60 == 0) {
      _unit = _Unit.hours;
      _amount = TextEditingController(text: '${m ~/ 60}');
    } else {
      _unit = _Unit.minutes;
      _amount = TextEditingController(text: '$m');
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final n = int.tryParse(_amount.text);
    if (n == null || n < 0) return;
    final minutes = switch (_unit) {
      _Unit.minutes => n,
      _Unit.hours => n * 60,
      _Unit.days => n * 24 * 60,
    };
    Navigator.pop(context, Reminder(minutes));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.reminderCustom),
      content: SizedBox(
        width: 360,
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: TextField(
                key: const Key('reminderAmount'),
                controller: _amount,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                onSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<_Unit>(
                key: const Key('reminderUnit'),
                initialValue: _unit,
                isExpanded: true,
                items: [
                  DropdownMenuItem(
                    value: _Unit.minutes,
                    child: Text(l10n.reminderUnitMinutes),
                  ),
                  DropdownMenuItem(
                    value: _Unit.hours,
                    child: Text(l10n.reminderUnitHours),
                  ),
                  DropdownMenuItem(
                    value: _Unit.days,
                    child: Text(l10n.reminderUnitDays),
                  ),
                ],
                onChanged: (u) => setState(() => _unit = u ?? _unit),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('reminderCustomOk'),
          onPressed: _submit,
          child: Text(l10n.commonOk),
        ),
      ],
    );
  }
}
