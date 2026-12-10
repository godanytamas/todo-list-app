import 'release.dart';

/// A roadmap időskálája.
enum RoadmapScale {
  month,
  quarter;

  static RoadmapScale parse(Object? v) =>
      values.where((s) => s.name == v).firstOrNull ?? month;

  /// Hány hónap egy időszak.
  int get months => this == month ? 1 : 3;
}

/// Az idővonal időszakai és a dátumok vízszintes helye.
class RoadmapTimeline {
  RoadmapTimeline._(this.scale, this.periods);

  /// Az idővonal a megadott dátumokat (és a mai napot) fogja át, elöl és
  /// hátul egy-egy üres időszakkal, legalább [minPeriods] időszakon.
  factory RoadmapTimeline.covering(
    Iterable<DateTime> dates, {
    required RoadmapScale scale,
    required DateTime now,
    int minPeriods = 6,
  }) {
    var first = periodStart(now, scale);
    var last = first;
    for (final d in dates) {
      final p = periodStart(d, scale);
      if (p.isBefore(first)) first = p;
      if (p.isAfter(last)) last = p;
    }
    first = _addMonths(first, -scale.months);
    last = _addMonths(last, scale.months);
    final periods = <DateTime>[];
    for (var p = first; !p.isAfter(last); p = _addMonths(p, scale.months)) {
      periods.add(p);
    }
    while (periods.length < minPeriods) {
      periods.add(_addMonths(periods.last, scale.months));
    }
    return RoadmapTimeline._(scale, periods);
  }

  final RoadmapScale scale;

  /// Az időszakok kezdőnapjai sorrendben.
  final List<DateTime> periods;

  DateTime get end => _addMonths(periods.last, scale.months);

  /// Az időszak kezdete, amelybe a [d] nap esik.
  static DateTime periodStart(DateTime d, RoadmapScale scale) => DateTime(
    d.year,
    scale == RoadmapScale.month ? d.month : ((d.month - 1) ~/ 3) * 3 + 1,
  );

  static DateTime _addMonths(DateTime d, int months) =>
      DateTime(d.year, d.month + months);

  /// A [d] nap vízszintes helye időszakokban mérve (0 = az első időszak
  /// eleje): az időszak sorszáma plusz a napok szerinti tört rész.
  double position(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    if (day.isBefore(periods.first)) return 0;
    if (!day.isBefore(end)) return periods.length.toDouble();
    final start = periodStart(day, scale);
    final index = periods.indexOf(start);
    final next = _addMonths(start, scale.months);
    final length = next.difference(start).inHours / 24;
    final offset = day.difference(start).inHours / 24;
    return index + offset / length;
  }
}

/// Egy release helye egy sávon belül: melyik sorba kerül, hogy a címkék
/// ne fedjék egymást.
class RoadmapItem {
  const RoadmapItem({
    required this.release,
    required this.start,
    required this.end,
    required this.row,
  });

  final Release release;

  /// Pixelben: a sáv / mérföldkő eleje és a címkével együtt a vége.
  final double start;
  final double end;
  final int row;
}

/// A release-ek elhelyezése sorokba (mohó): a következő release abba az
/// első sorba kerül, ahol az előző elem már véget ért. A dátum nélküli
/// release-ek kimaradnak (külön listában látszanak).
///
/// [x]: dátum → pixel; [labelWidth]: a címke becsült szélessége.
List<RoadmapItem> layoutRoadmapRows(
  List<Release> releases, {
  required double Function(DateTime) x,
  required double labelWidth,
  double gap = 8,
}) {
  final dated = [
    for (final r in releases)
      if (r.targetDate != null) r,
  ];
  double startOf(Release r) {
    final s = r.startDate;
    final t = r.targetDate!;
    return s != null && s.isBefore(t) ? x(s) : x(t) - 7;
  }

  dated.sort((a, b) => startOf(a).compareTo(startOf(b)));
  final rowEnds = <double>[];
  final items = <RoadmapItem>[];
  for (final r in dated) {
    final start = startOf(r);
    final end = x(r.targetDate!) + 12 + labelWidth;
    var row = rowEnds.indexWhere((e) => e + gap <= start);
    if (row < 0) {
      row = rowEnds.length;
      rowEnds.add(end);
    } else {
      rowEnds[row] = end;
    }
    items.add(RoadmapItem(release: r, start: start, end: end, row: row));
  }
  return items;
}
