import 'package:intl/intl.dart';

import '../l10n/l10n.dart';

/// Dátumokkal kapcsolatos segédfüggvények (helyi idő szerint).
abstract final class AppDates {
  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Rövid, emberi formátum az aktuális nyelven: "Ma 14:30", "Holnap",
  /// "dec. 3.", "2027. jan. 5."
  static String friendly(
    DateTime date,
    AppLocalizations l10n, {
    bool withTime = false,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final diff = startOfDay(date).difference(startOfDay(n)).inDays;
    final time = withTime ? ' ${DateFormat.Hm().format(date)}' : '';

    final String label;
    if (diff == 0) {
      label = l10n.dateToday;
    } else if (diff == 1) {
      label = l10n.dateTomorrow;
    } else if (diff == -1) {
      label = l10n.dateYesterday;
    } else if (date.year == n.year) {
      label = DateFormat.MMMd().format(date);
    } else {
      label = DateFormat.yMMMd().format(date);
    }
    return '$label$time';
  }
}
