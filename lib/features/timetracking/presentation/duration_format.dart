import '../../../core/l10n/l10n.dart';

/// Percek emberi formában: „1 ó 30 p”, „2 ó”, „45 p” (angolul 1h 30m).
String formatMinutes(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return l10n.durationM(m);
  if (m == 0) return l10n.durationH(h);
  return l10n.durationHm(h, m);
}

/// Órák tizedes alakban (táblázatba másoláshoz): 90 → „1.5”.
String decimalHours(int minutes) {
  final v = minutes / 60;
  return v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
}
