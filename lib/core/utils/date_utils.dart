import 'package:intl/intl.dart';

/// Dátumokkal kapcsolatos segédfüggvények (helyi idő szerint).
abstract final class AppDates {
  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59, 999);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Rövid, emberi formátum: "Ma 14:30", "Holnap", "dec. 3.", "2027. jan. 5."
  static String friendly(DateTime date, {bool withTime = false, DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = startOfDay(n);
    final day = startOfDay(date);
    final diff = day.difference(today).inDays;
    final time = withTime ? ' ${DateFormat.Hm('hu').format(date)}' : '';

    final String label;
    if (diff == 0) {
      label = 'Ma';
    } else if (diff == 1) {
      label = 'Holnap';
    } else if (diff == -1) {
      label = 'Tegnap';
    } else if (date.year == n.year) {
      label = DateFormat.MMMd('hu').format(date);
    } else {
      label = DateFormat.yMMMd('hu').format(date);
    }
    return '$label$time';
  }
}
