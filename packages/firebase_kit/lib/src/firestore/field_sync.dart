import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

/// Mezőcsoport-szintű szinkron bélyegek az ütközések felismeréséhez.
///
/// A közös dokumentumok (pl. megosztott feladat, jegyzet) minden írása a
/// megváltozott mezőcsoportokhoz bélyeget tesz a `sync.<csoport>` alá:
///
/// | kulcs | jelentés |
/// | --- | --- |
/// | `b` | a szerkesztés alapjának (a módosítás előtti értéknek) a hash-e |
/// | `h` | az új érték hash-e |
/// | `w` | az író eszköz (munkamenet) azonosítója |
/// | `u` | az író felhasználó azonosítója |
/// | `m` | igaz, ha az írás összefésülés eredménye (pl. közös szerkesztés), |
/// |     | így a korábbi változásokat már tartalmazza |
///
/// Mivel minden írás csak a saját csoportjainak bélyegét cseréli (pontozott
/// mezőútvonallal), a bélyeg a csoport következő módosításáig megmarad:
/// így az is kiderül, ha valaki (pl. offline szerkesztés után) egy olyan
/// állapotra építve írt, amely a mi változásunkat még nem tartalmazta.
abstract final class FieldSync {
  /// A bélyegeket tartalmazó mező neve a dokumentumban.
  static const field = 'sync';

  /// Összehasonlítható, JSON-ba írható alak: rendezett kulcsok, az
  /// időbélyegek mikroszekundumként.
  static Object? canonical(Object? v) {
    if (v is Timestamp) return {r'$ts': v.microsecondsSinceEpoch};
    if (v is DateTime) return {r'$ts': v.toUtc().microsecondsSinceEpoch};
    if (v is Map) {
      final keys = [for (final k in v.keys) '$k']..sort();
      return {for (final k in keys) k: canonical(v[k])};
    }
    if (v is Iterable) return [for (final e in v) canonical(e)];
    if (v is double && v.isFinite && v == v.truncateToDouble()) {
      return v.toInt();
    }
    return v;
  }

  /// Az érték kanonikus JSON szövege.
  static String encode(Object? v) => jsonEncode(canonical(v));

  /// Az [encode] visszafejtése Firestore-ba írható értékké.
  static Object? decode(String s) => _restore(jsonDecode(s));

  static Object? _restore(Object? v) {
    if (v is Map) {
      if (v.length == 1 && v[r'$ts'] is int) {
        return Timestamp.fromMicrosecondsSinceEpoch(v[r'$ts'] as int);
      }
      return <String, Object?>{
        for (final e in v.entries) '${e.key}': _restore(e.value),
      };
    }
    if (v is List) return [for (final e in v) _restore(e)];
    return v;
  }

  /// Rövid, stabil hash (az érték kanonikus alakjából).
  static String hash(Object? v) =>
      sha1.convert(utf8.encode(encode(v))).toString().substring(0, 16);

  /// Igaz, ha a két érték kanonikusan azonos.
  static bool same(Object? a, Object? b) => encode(a) == encode(b);

  /// A [next]-ben a [base]-hez képest megváltozott csoportok.
  static Set<String> changed(
    Map<String, Object?> base,
    Map<String, Object?> next,
  ) => {
    for (final k in next.keys)
      if (!same(base[k], next[k])) k,
  };

  /// Bélyegek a megadott csoportokhoz, `update()`-be írható alakban
  /// (`sync.<csoport>` kulcsokkal).
  static Map<String, Object?> stamps({
    required Map<String, Object?> base,
    required Map<String, Object?> next,
    required Iterable<String> groups,
    required String writer,
    required String uid,
    bool merge = false,
  }) => {
    for (final g in groups)
      '$field.$g': {
        'b': hash(base[g]),
        'h': hash(next[g]),
        'w': writer,
        'u': uid,
        if (merge) 'm': true,
      },
  };
}

/// Egy mezőcsoport utolsó írásának bélyege (lásd [FieldSync]).
class FieldStamp {
  const FieldStamp({
    required this.base,
    required this.hash,
    required this.writer,
    required this.uid,
    this.merge = false,
  });

  final String base;
  final String hash;
  final String writer;
  final String uid;
  final bool merge;

  static FieldStamp? from(Object? raw) {
    if (raw is! Map) return null;
    final b = raw['b'], h = raw['h'], w = raw['w'], u = raw['u'];
    if (b is! String || h is! String || w is! String) return null;
    return FieldStamp(
      base: b,
      hash: h,
      writer: w,
      uid: u is String ? u : '',
      merge: raw['m'] == true,
    );
  }

  /// A dokumentum összes bélyege csoportonként.
  static Map<String, FieldStamp> allOf(Map<String, Object?> doc) {
    final raw = doc[FieldSync.field];
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        if (FieldStamp.from(e.value) case final s?) '${e.key}': s,
    };
  }
}

/// Az író eszköz adatai és a saját írások naplózása: a repository-k ezen
/// keresztül bélyegzik a közös dokumentumok írásait.
class SyncWriter {
  SyncWriter({required this.writer, required this.uid, this.onWrite});

  /// Az eszköz (telepítés) azonosítója.
  final String writer;
  final String uid;

  /// A saját írás után hívódik a megváltozott csoportok új értékével (az
  /// app ebből vezeti a naplót, amivel később észreveszi, ha valaki
  /// felülírta).
  final void Function(
    String collection,
    String docId,
    Map<String, Object?> values,
  )?
  onWrite;

  /// A megváltozott csoportok bélyegei; a változást naplózza is.
  /// Ha nincs változás, üres.
  Map<String, Object?> stamp(
    String collection,
    String docId, {
    required Map<String, Object?> base,
    required Map<String, Object?> next,
    Iterable<String>? groups,
    bool merge = false,
  }) {
    final changed = groups?.toSet() ?? FieldSync.changed(base, next);
    if (changed.isEmpty) return const {};
    onWrite?.call(collection, docId, {for (final g in changed) g: next[g]});
    return FieldSync.stamps(
      base: base,
      next: next,
      groups: changed,
      writer: writer,
      uid: uid,
      merge: merge,
    );
  }
}
