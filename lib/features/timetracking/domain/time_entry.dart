/// Egy feladatra ráfordított idő bejegyzése.
///
/// A feladat dokumentumában, a `timeEntries` tömbben tároljuk. Minden
/// mező egyszerű érték (a nap `yyyy-MM-dd` szöveg), így a bejegyzés
/// `arrayUnion` / `arrayRemove` művelettel atomikusan hozzáadható és
/// törölhető, és két felhasználó egyidejű rögzítése sem írja felül egymást.
class TimeEntry {
  const TimeEntry({
    required this.id,
    required this.uid,
    required this.minutes,
    required this.day,
    this.note = '',
    this.createdAt = 0,
  });

  /// Egy bejegyzés legfeljebb ennyi perc lehet (24 óra).
  static const maxMinutes = 24 * 60;

  final String id;

  /// Ki rögzítette (kinek a munkaideje).
  final String uid;

  /// Ráfordított idő percben.
  final int minutes;

  /// A munka napja (helyi idő szerint, időpont nélkül).
  final DateTime day;

  /// Rövid megjegyzés (mit csinált).
  final String note;

  /// A rögzítés ideje (ezredmásodperc), a sorrendhez.
  final int createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'uid': uid,
    'minutes': minutes,
    'day': dayKey(day),
    'note': note,
    'createdAt': createdAt,
  };

  static TimeEntry? fromMap(Object? m) {
    if (m is! Map) return null;
    final id = m['id'], uid = m['uid'], minutes = m['minutes'];
    final day = parseDay(m['day']);
    if (id is! String || uid is! String || minutes is! num || day == null) {
      return null;
    }
    final created = m['createdAt'];
    return TimeEntry(
      id: id,
      uid: uid,
      minutes: minutes.toInt(),
      day: day,
      note: m['note'] as String? ?? '',
      createdAt: created is num ? created.toInt() : 0,
    );
  }

  static List<TimeEntry> listFrom(Object? value) => value is List
      ? [for (final m in value) ?fromMap(m)]
      : const <TimeEntry>[];

  /// `yyyy-MM-dd` (helyi nap).
  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime? parseDay(Object? v) {
    if (v is! String) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(v);
    if (m == null) return null;
    return DateTime(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    );
  }
}

/// Időtartam szöveges megadása és megjelenítése.
abstract final class TimeDurations {
  /// Percek a beírt szövegből, vagy null, ha nem értelmezhető.
  ///
  /// Elfogadott alakok: `1:30`, `1,5` / `1.5` (óra), `90p` / `90m` /
  /// `90 perc` / `90min`, `2ó` / `2h` / `2 óra`, `1ó 30p`, `1h30m`. Egy
  /// puszta egész szám órát jelent (`2` = 2 óra).
  static int? parse(String input) {
    final s = input.trim().toLowerCase().replaceAll(',', '.');
    if (s.isEmpty) return null;
    int? result;
    final colon = RegExp(r'^(\d{1,2}):([0-5]\d)$').firstMatch(s);
    if (colon != null) {
      result = int.parse(colon.group(1)!) * 60 + int.parse(colon.group(2)!);
    } else if (RegExp(r'^\d+(\.\d+)?$').hasMatch(s)) {
      result = (double.parse(s) * 60).round();
    } else {
      final re = RegExp(
        r'(\d+(?:\.\d+)?)\s*(óra|ora|ó|o|hours?|hrs?|h|perc|p|minutes?|mins?|m)',
      );
      var total = 0.0;
      var any = false;
      for (final m in re.allMatches(s)) {
        any = true;
        final n = double.parse(m.group(1)!);
        final unit = m.group(2)!;
        final isHour = const {
          'óra', 'ora', 'ó', 'o', 'hour', 'hours', 'hr', 'hrs', 'h', //
        }.contains(unit);
        total += isHour ? n * 60 : n;
      }
      if (!any || s.replaceAll(re, '').trim().isNotEmpty) return null;
      result = total.round();
    }
    if (result <= 0 || result > TimeEntry.maxMinutes) return null;
    return result;
  }
}

/// Bejegyzés a feladat adataival (a kimutatáshoz).
typedef TaskTimeEntry = ({
  TimeEntry entry,
  String taskId,
  String taskTitle,
  String projectId,
});

/// Havi kimutatás: a hónap bejegyzései összesítve.
class MonthlyTimeReport {
  MonthlyTimeReport._(this.month, this.entries);

  /// A [month] hónapjába eső bejegyzések. [uid] megadásakor csak az ő
  /// bejegyzései.
  factory MonthlyTimeReport.build(
    Iterable<TaskTimeEntry> all,
    DateTime month, {
    String? uid,
  }) {
    final list =
        [
          for (final e in all)
            if (e.entry.day.year == month.year &&
                e.entry.day.month == month.month &&
                (uid == null || e.entry.uid == uid))
              e,
        ]..sort((a, b) {
          final d = b.entry.day.compareTo(a.entry.day);
          return d != 0 ? d : b.entry.createdAt.compareTo(a.entry.createdAt);
        });
    return MonthlyTimeReport._(DateTime(month.year, month.month), list);
  }

  /// A hónap első napja.
  final DateTime month;

  /// A bejegyzések, a legújabb nap elöl.
  final List<TaskTimeEntry> entries;

  int get totalMinutes => entries.fold(0, (s, e) => s + e.entry.minutes);

  bool get isEmpty => entries.isEmpty;

  /// Percek projektenként (gyors lista: üres azonosító), csökkenő sorrend.
  List<MapEntry<String, int>> get byProject => _sum((e) => e.projectId);

  /// Percek feladatonként, csökkenő sorrend.
  List<MapEntry<String, int>> get byTask => _sum((e) => e.taskId);

  /// Percek felhasználónként, csökkenő sorrend.
  List<MapEntry<String, int>> get byUser => _sum((e) => e.entry.uid);

  /// Percek a hónap napjai szerint (index 0 = 1-je).
  List<int> get byDay {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final out = List.filled(days, 0);
    for (final e in entries) {
      out[e.entry.day.day - 1] += e.entry.minutes;
    }
    return out;
  }

  /// Percek a hónap napjai és azon belül projektek szerint (index 0 =
  /// 1-je; a projekt azonosítója → perc, gyors lista: üres azonosító).
  List<Map<String, int>> get byDayAndProject {
    final days = DateTime(month.year, month.month + 1, 0).day;
    final out = [for (var i = 0; i < days; i++) <String, int>{}];
    for (final e in entries) {
      out[e.entry.day.day - 1].update(
        e.projectId,
        (v) => v + e.entry.minutes,
        ifAbsent: () => e.entry.minutes,
      );
    }
    return out;
  }

  /// Hány különböző napon volt rögzített munka.
  int get activeDays => byDay.where((m) => m > 0).length;

  List<MapEntry<String, int>> _sum(String Function(TaskTimeEntry) key) {
    final map = <String, int>{};
    for (final e in entries) {
      map.update(
        key(e),
        (v) => v + e.entry.minutes,
        ifAbsent: () => e.entry.minutes,
      );
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }
}
