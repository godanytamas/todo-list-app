import 'package:firebase_kit/firebase_kit.dart';

/// Egy saját írás nyoma: melyik dokumentum melyik mezőcsoportját milyen
/// értékre állítottuk. Ebből derül ki később, ha valaki a változásunkat
/// nem látva felülírta (lásd [evaluateEntry]).
class SyncJournalEntry {
  const SyncJournalEntry({
    required this.collection,
    required this.docId,
    required this.group,
    required this.value,
    required this.at,
    this.seen = false,
  });

  final String collection;
  final String docId;
  final String group;

  /// Az érték kanonikus alakja (`FieldSync.encode`).
  final String value;
  final DateTime at;

  /// Láttuk-e már az írásunkat a dokumentumban (a saját bélyegünkkel).
  /// Addig a dokumentum korábbi állapota nem számít ütközésnek.
  final bool seen;

  SyncJournalEntry markSeen() => SyncJournalEntry(
    collection: collection,
    docId: docId,
    group: group,
    value: value,
    at: at,
    seen: true,
  );

  /// Igaz, ha a [stamp] a mi (erre az értékre szóló) írásunké.
  bool isOwn(FieldStamp? stamp, String writer) =>
      stamp != null && stamp.writer == writer && stamp.hash == hash;

  String get hash => FieldSync.hash(FieldSync.decode(value));
  String get docKey => '$collection/$docId';
  String get key => '$docKey/$group';

  Map<String, Object?> toJson() => {
    'c': collection,
    'd': docId,
    'g': group,
    'v': value,
    'at': at.millisecondsSinceEpoch,
    if (seen) 'seen': true,
  };

  static SyncJournalEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final c = j['c'], d = j['d'], g = j['g'], v = j['v'], at = j['at'];
    if (c is! String || d is! String || g is! String || v is! String) {
      return null;
    }
    return SyncJournalEntry(
      collection: c,
      docId: d,
      group: g,
      value: v,
      at: DateTime.fromMillisecondsSinceEpoch(at is int ? at : 0),
      seen: j['seen'] == true,
    );
  }
}

/// Egy felismert ütközés: a saját változásunkat ([mine]) valaki más
/// ([byUid]) felülírta a jelenlegi értékkel ([theirs]).
class SyncConflict {
  const SyncConflict({
    required this.collection,
    required this.docId,
    required this.group,
    required this.title,
    required this.projectId,
    required this.mine,
    required this.theirs,
    required this.byUid,
    required this.at,
  });

  final String collection;
  final String docId;
  final String group;

  /// A feladat / jegyzet címe a felismeréskor.
  final String title;
  final String projectId;

  /// Kanonikus értékek (`FieldSync.encode`).
  final String mine;
  final String theirs;
  final String byUid;
  final DateTime at;

  String get key => '$collection/$docId/$group';

  Map<String, Object?> toJson() => {
    'c': collection,
    'd': docId,
    'g': group,
    't': title,
    'p': projectId,
    'mine': mine,
    'theirs': theirs,
    'by': byUid,
    'at': at.millisecondsSinceEpoch,
  };

  static SyncConflict? fromJson(Object? j) {
    if (j is! Map) return null;
    final c = j['c'], d = j['d'], g = j['g'], mine = j['mine'];
    final theirs = j['theirs'], at = j['at'];
    if (c is! String ||
        d is! String ||
        g is! String ||
        mine is! String ||
        theirs is! String) {
      return null;
    }
    return SyncConflict(
      collection: c,
      docId: d,
      group: g,
      title: j['t'] as String? ?? '',
      projectId: j['p'] as String? ?? '',
      mine: mine,
      theirs: theirs,
      byUid: j['by'] as String? ?? '',
      at: DateTime.fromMillisecondsSinceEpoch(at is int ? at : 0),
    );
  }
}

/// Egy naplóbejegyzés állapota a dokumentum aktuális állapota alapján.
enum SyncVerdict {
  /// Még nincs döntés (pl. az írásunk még nem ért fel a szerverre).
  pending,

  /// Rendben: más a mi változásunkra építve írt, vagy ugyanazt az értéket
  /// állította be, vagy a dokumentum törlődött. A bejegyzés elhagyható.
  settled,

  /// Ütközés: más a változásunkat nem látva felülírta.
  conflict,
}

/// A [entry] bejegyzés értékelése a dokumentum jelenlegi állapotából.
///
/// - [exists]: létezik-e még a dokumentum;
/// - [current]: a csoport jelenlegi (összehasonlítható) értéke;
/// - [stamp]: a csoport utolsó írásának bélyege;
/// - [writer]: ennek az eszköznek az azonosítója.
SyncVerdict evaluateEntry(
  SyncJournalEntry entry, {
  required bool exists,
  required Object? current,
  required FieldStamp? stamp,
  required String writer,
}) {
  if (!exists) return SyncVerdict.settled;
  // Amíg az írásunk nem látszott, a korábbi állapot nem mérvadó.
  if (!entry.seen && !entry.isOwn(stamp, writer)) return SyncVerdict.pending;
  final mine = entry.hash;
  if (FieldSync.hash(current) == mine) {
    // Az érték a miénk: ha a bélyeg is a miénk, az írásunk még élő
    // (később felülírhatják), egyébként más ugyanerre állította.
    return stamp != null && stamp.writer == writer && stamp.hash == mine
        ? SyncVerdict.pending
        : SyncVerdict.settled;
  }
  if (stamp == null) return SyncVerdict.pending;
  if (stamp.writer == writer) {
    // Azóta mi magunk írtuk felül (pl. egy másik képernyőről).
    return stamp.hash == mine ? SyncVerdict.pending : SyncVerdict.settled;
  }
  // Valaki más írt utoljára: ha a mi értékünkből indult, vagy az írás
  // összefésülés (közös szerkesztés), akkor rendben van.
  if (stamp.merge || stamp.base == mine) return SyncVerdict.settled;
  return SyncVerdict.conflict;
}
