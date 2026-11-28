/// Emlékeztető: értesítés a határidő előtt [minutesBefore] perccel
/// (0 = a határidő idejében).
class Reminder {
  const Reminder(this.minutesBefore) : assert(minutesBefore >= 0);

  final int minutesBefore;

  /// Időpont nélküli határidőnél ekkor számít a „határidő ideje”.
  static const allDayHour = 9;

  /// Gyakori választások a szerkesztőben.
  static const presets = [
    0,
    5,
    15,
    30,
    60,
    120,
    24 * 60,
    2 * 24 * 60,
    7 * 24 * 60,
  ];

  /// Az értesítés időpontja a határidő alapján.
  DateTime remindAt(DateTime due, {required bool hasTime}) {
    final base = hasTime
        ? due
        : DateTime(due.year, due.month, due.day, allDayHour);
    return base.subtract(Duration(minutes: minutesBefore));
  }

  Map<String, Object?> toMap() => {'minutesBefore': minutesBefore};

  static Reminder? fromMap(Object? value) {
    if (value is! Map) return null;
    final m = value['minutesBefore'];
    return m is num && m >= 0 ? Reminder(m.toInt()) : null;
  }

  @override
  bool operator ==(Object other) =>
      other is Reminder && other.minutesBefore == minutesBefore;

  @override
  int get hashCode => minutesBefore.hashCode;
}
