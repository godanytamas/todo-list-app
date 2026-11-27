/// Az ismétlődés egysége.
enum RecurrenceUnit {
  day,
  week,
  month,
  year;

  static RecurrenceUnit? fromName(Object? name) =>
      values.where((u) => u.name == name).firstOrNull;
}

/// Ütemezett (ismétlődő) feladat szabálya: minden [interval]. nap / hét /
/// hónap / év. Heti ismétlődésnél a [weekdays] adja meg a napokat
/// (1 = hétfő … 7 = vasárnap, mint a [DateTime.weekday]); pl. „minden
/// második csütörtökön”: `Recurrence(unit: week, interval: 2, weekdays: {4})`.
class Recurrence {
  const Recurrence({
    required this.unit,
    this.interval = 1,
    this.weekdays = const {},
  }) : assert(interval >= 1);

  final RecurrenceUnit unit;
  final int interval;
  final Set<int> weekdays;

  Recurrence copyWith({
    RecurrenceUnit? unit,
    int? interval,
    Set<int>? weekdays,
  }) => Recurrence(
    unit: unit ?? this.unit,
    interval: interval ?? this.interval,
    weekdays: weekdays ?? this.weekdays,
  );

  /// A [from] utáni következő előfordulás (a napon belüli időpont marad).
  DateTime nextAfter(DateTime from) {
    switch (unit) {
      case RecurrenceUnit.day:
        return _addDays(from, interval);
      case RecurrenceUnit.week:
        final days = weekdays.isEmpty ? {from.weekday} : weekdays;
        // A [from] hetének hétfője az első hét; csak minden [interval].
        // hét napjai jönnek szóba.
        final weekStart = _dateOnly(_addDays(from, 1 - from.weekday));
        for (var i = 1; i <= 7 * interval + 7; i++) {
          final d = _addDays(from, i);
          final weeks = _dateOnly(d).difference(weekStart).inDays ~/ 7;
          if (weeks % interval == 0 && days.contains(d.weekday)) return d;
        }
        return _addDays(from, 7 * interval); // nem fordulhat elő
      case RecurrenceUnit.month:
        return _addMonths(from, interval);
      case RecurrenceUnit.year:
        return _addMonths(from, 12 * interval);
    }
  }

  /// A következő esedékesség teljesítéskor: a határidő utáni első olyan
  /// előfordulás, ami már nem a mai napra vagy korábbra esik (így egy
  /// lejárt napi feladat holnapra ugrik, nem tegnapra).
  DateTime nextDue(DateTime? due, DateTime now) {
    final today = _dateOnly(now);
    var next = nextAfter(due ?? now);
    while (!_dateOnly(next).isAfter(today)) {
      next = nextAfter(next);
    }
    return next;
  }

  Map<String, Object?> toMap() => {
    'unit': unit.name,
    'interval': interval,
    'weekdays': (weekdays.toList()..sort()),
  };

  static Recurrence? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final unit = RecurrenceUnit.fromName(raw['unit']);
    if (unit == null) return null;
    final interval = (raw['interval'] as num?)?.toInt() ?? 1;
    final days = raw['weekdays'];
    return Recurrence(
      unit: unit,
      interval: interval < 1 ? 1 : interval,
      weekdays: {
        if (days is List)
          for (final d in days)
            if (d is num && d >= 1 && d <= 7) d.toInt(),
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Recurrence &&
      other.unit == unit &&
      other.interval == interval &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.containsAll(weekdays);

  @override
  int get hashCode =>
      Object.hash(unit, interval, Object.hashAllUnordered(weekdays));

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  // Naptári napok hozzáadása (nyári időszámítás váltáskor sem csúszik).
  static DateTime _addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days, d.hour, d.minute, d.second);

  // Hónapok hozzáadása; ha a nap nem létezik (pl. jan. 31. → feb.), a hónap
  // utolsó napja lesz.
  static DateTime _addMonths(DateTime d, int months) {
    final target = DateTime(d.year, d.month + months);
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      d.day > lastDay ? lastDay : d.day,
      d.hour,
      d.minute,
      d.second,
    );
  }
}
