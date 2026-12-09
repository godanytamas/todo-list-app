import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/adaptive_dropdown.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/recurrence.dart';
import '../../../../core/theme/app_font_sizes.dart';

/// Ismétlődés szövegesen, pl. „2 hetente · cs” / „Every 2 weeks · Thu”.
abstract final class RecurrenceText {
  static String describe(Recurrence r, AppLocalizations l10n) {
    final base = switch (r.unit) {
      RecurrenceUnit.day => l10n.recurEveryDays(r.interval),
      RecurrenceUnit.week => l10n.recurEveryWeeks(r.interval),
      RecurrenceUnit.month => l10n.recurEveryMonths(r.interval),
      RecurrenceUnit.year => l10n.recurEveryYears(r.interval),
    };
    if (r.unit != RecurrenceUnit.week || r.weekdays.isEmpty) return base;
    final days = (r.weekdays.toList()..sort()).map(weekdayShort).join(', ');
    return '$base · $days';
  }

  /// A hét napjának rövid neve az aktuális nyelven (1 = hétfő).
  static String weekdayShort(int weekday) =>
      DateFormat.E().format(DateTime(2024, 1, weekday)); // 2024.01.01: hétfő
}

/// Ismétlődés beállítása a feladat szerkesztőjében: egység (nem ismétlődik /
/// napi / heti / havi / éves), gyakoriság (minden N.), hetinél a napok.
class RecurrencePicker extends StatelessWidget {
  const RecurrencePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.startWeekday,
  });

  final Recurrence? value;
  final ValueChanged<Recurrence?> onChanged;

  /// Heti ismétlődés bekapcsolásakor ez a nap lesz kiválasztva (a határidő
  /// napja), ha van.
  final int? startWeekday;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = value;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdaptiveDropdown<RecurrenceUnit?>(
          key: const Key('recurrenceUnit'),
          value: r?.unit,
          sheetTitle: l10n.taskRecurrence,
          style: AppTheme.taskFieldStyle(context),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.repeat_rounded),
          ),
          items: [
            DropdownMenuItem(value: null, child: Text(l10n.recurNone)),
            DropdownMenuItem(
              value: RecurrenceUnit.day,
              child: Text(l10n.recurEveryDays(1)),
            ),
            DropdownMenuItem(
              value: RecurrenceUnit.week,
              child: Text(l10n.recurEveryWeeks(1)),
            ),
            DropdownMenuItem(
              value: RecurrenceUnit.month,
              child: Text(l10n.recurEveryMonths(1)),
            ),
            DropdownMenuItem(
              value: RecurrenceUnit.year,
              child: Text(l10n.recurEveryYears(1)),
            ),
          ],
          onChanged: (unit) => onChanged(
            unit == null
                ? null
                : Recurrence(
                    unit: unit,
                    interval: r?.interval ?? 1,
                    weekdays: unit == RecurrenceUnit.week
                        ? (r?.weekdays.isNotEmpty ?? false)
                              ? r!.weekdays
                              : {startWeekday ?? DateTime.now().weekday}
                        : const {},
                  ),
          ),
        ),
        if (r != null) ...[
          const SizedBox(height: 8),
          // Gyakoriság: minden N. nap / hét / hónap / év.
          Row(
            children: [
              IconButton.outlined(
                key: const Key('recurrenceLess'),
                tooltip: l10n.recurLess,
                icon: const Icon(Icons.remove),
                onPressed: r.interval > 1
                    ? () => onChanged(r.copyWith(interval: r.interval - 1))
                    : null,
              ),
              Expanded(
                child: Text(
                  RecurrenceText.describe(r.copyWith(weekdays: {}), l10n),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: AppFontSizes.taskRecurrenceSummary,
                  ),
                ),
              ),
              IconButton.outlined(
                key: const Key('recurrenceMore'),
                tooltip: l10n.recurMore,
                icon: const Icon(Icons.add),
                onPressed: r.interval < 99
                    ? () => onChanged(r.copyWith(interval: r.interval + 1))
                    : null,
              ),
            ],
          ),
          if (r.unit == RecurrenceUnit.week) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var d = 1; d <= 7; d++)
                  FilterChip(
                    label: Text(RecurrenceText.weekdayShort(d)),
                    labelStyle: TextStyle(
                      color: AppTheme.chipForeground(
                        context,
                        r.weekdays.contains(d),
                      ),
                    ),
                    showCheckmark: false,
                    selected: r.weekdays.contains(d),
                    onSelected: (on) {
                      final days = {...r.weekdays};
                      on ? days.add(d) : days.remove(d);
                      // Legalább egy nap mindig ki van választva.
                      if (days.isNotEmpty) {
                        onChanged(r.copyWith(weekdays: days));
                      }
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          Text(
            l10n.recurHint,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: AppFontSizes.taskEditorHint,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
