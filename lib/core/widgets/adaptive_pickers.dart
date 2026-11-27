import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import 'breakpoints.dart';

/// Dátumválasztó: széles képernyőn párbeszédablak, telefonon alulról
/// felúszó panel.
Future<DateTime?> showAdaptiveDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  if (Breakpoints.isWide(context)) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }
  return showModalBottomSheet<DateTime>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _DateSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

/// Időpontválasztó szöveges bevitellel: széles képernyőn párbeszédablak,
/// telefonon alulról felúszó panel.
Future<TimeOfDay?> showAdaptiveTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  if (Breakpoints.isWide(context)) {
    return showTimePicker(
      context: context,
      initialEntryMode: TimePickerEntryMode.inputOnly,
      initialTime: initialTime,
    );
  }
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _TimeSheet(initialTime: initialTime),
  );
}

class _SheetActions extends StatelessWidget {
  const _SheetActions({required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.commonCancel),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            key: const Key('pickerConfirm'),
            onPressed: onConfirm,
            child: const Text('OK'),
          ),
        ),
      ],
    ),
  );
}

class _DateSheet extends StatefulWidget {
  const _DateSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  late DateTime _value = widget.initialDate;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      key: const Key('dateSheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        CalendarDatePicker(
          initialDate: _value,
          firstDate: widget.firstDate,
          lastDate: widget.lastDate,
          onDateChanged: (d) => setState(() => _value = d),
        ),
        _SheetActions(onConfirm: () => Navigator.pop(context, _value)),
      ],
    ),
  );
}

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late final _hour = TextEditingController(
    text: widget.initialTime.hour.toString().padLeft(2, '0'),
  );
  late final _minute = TextEditingController(
    text: widget.initialTime.minute.toString().padLeft(2, '0'),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  void _submit() {
    final h = int.tryParse(_hour.text);
    final m = int.tryParse(_minute.text);
    if (h == null || m == null || h > 23 || m > 59) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, TimeOfDay(hour: h, minute: m));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget field(TextEditingController c, Key key, {bool last = false}) =>
        SizedBox(
          width: 96,
          child: TextField(
            key: key,
            controller: c,
            autofocus: !last,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            textInputAction: last ? TextInputAction.done : TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            style: theme.textTheme.displaySmall,
            onTap: () => c.selection = TextSelection(
              baseOffset: 0,
              extentOffset: c.text.length,
            ),
            onSubmitted: last ? (_) => _submit() : null,
          ),
        );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          key: const Key('timeSheet'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.taskTime, style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                field(_hour, const Key('timeHour')),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(':', style: theme.textTheme.displaySmall),
                ),
                field(_minute, const Key('timeMinute'), last: true),
              ],
            ),
            if (_invalid)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  context.l10n.timeInvalid,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            _SheetActions(onConfirm: _submit),
          ],
        ),
      ),
    );
  }
}
