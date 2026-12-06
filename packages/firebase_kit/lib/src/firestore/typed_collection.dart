import 'package:cloud_firestore/cloud_firestore.dart';

import 'sync_errors.dart';

/// Egy dokumentum azonosítóból és nyers adatból modellt készít.
typedef DocDecoder<T> = T Function(String id, Map<String, dynamic> data);

/// Modellből nyers Firestore adatot készít (az azonosító nélkül).
typedef DocEncoder<T> = Map<String, dynamic> Function(T value);

/// Lekérdezés testreszabása (where, orderBy, limit...).
typedef QueryBuilder = Query<Map<String, dynamic>> Function(
  Query<Map<String, dynamic>> query,
);

/// Típusos CRUD műveletek egy Firestore kollekció fölött.
///
/// Valós idejű folyamokat ad (`watch*`), így minden eszközön azonnal
/// megjelennek a máshol végzett módosítások.
class TypedCollection<T> {
  TypedCollection({
    required CollectionReference<Map<String, dynamic>> reference,
    required this.fromFirestore,
    required this.toFirestore,
  }) : _ref = reference;

  final CollectionReference<Map<String, dynamic>> _ref;
  final DocDecoder<T> fromFirestore;
  final DocEncoder<T> toFirestore;

  String get path => _ref.path;

  /// Új, egyedi dokumentum-azonosító generálása (offline is működik).
  String newId() => _ref.doc().id;

  Stream<List<T>> watchAll({QueryBuilder? query}) {
    final q = query == null ? _ref : query(_ref);
    return q.snapshots().map(
          (snap) => snap.docs
              .map((d) => fromFirestore(d.id, d.data()))
              .toList(growable: false),
        );
  }

  Stream<T?> watch(String id) => _ref.doc(id).snapshots().map((d) {
        final data = d.data();
        return data == null ? null : fromFirestore(d.id, data);
      });

  Future<List<T>> getAll({QueryBuilder? query}) async {
    final q = query == null ? _ref : query(_ref);
    final snap = await q.get();
    return snap.docs.map((d) => fromFirestore(d.id, d.data())).toList();
  }

  /// A dokumentum nyers adatai a helyi gyorsítótárból (hálózat nélkül,
  /// azonnal). Ha nincs a gyorsítótárban, kivételt dob.
  Future<Map<String, dynamic>?> getCachedData(String id) async {
    final d = await _ref.doc(id).get(const GetOptions(source: Source.cache));
    return d.data();
  }

  Future<T?> get(String id) async {
    final d = await _ref.doc(id).get();
    final data = d.data();
    return data == null ? null : fromFirestore(d.id, data);
  }

  /// Létrehozás vagy felülírás a megadott azonosítóval.
  ///
  /// Nem várjuk meg a szerver visszaigazolását offline módban, ezért a
  /// visszatérő Future-t a hívó nyugodtan figyelmen kívül hagyhatja.
  Future<void> set(String id, T value, {bool merge = false}) =>
      SyncErrors.watch(
        _ref.doc(id).set(toFirestore(value), SetOptions(merge: merge)),
        path: '$path/$id',
      );

  /// Új dokumentum generált azonosítóval; az azonosítót adja vissza.
  Future<String> add(T value) async {
    final doc = _ref.doc();
    await doc.set(toFirestore(value));
    return doc.id;
  }

  Future<void> update(String id, Map<String, Object?> fields) =>
      SyncErrors.watch(_ref.doc(id).update(fields), path: '$path/$id');

  Future<void> delete(String id) => SyncErrors.watch(_ref.doc(id).delete());

  /// Több dokumentum törlése egy kötegben (max. 500 / köteg).
  Future<void> deleteWhere(QueryBuilder query) async {
    final snap = await query(_ref).get();
    final db = _ref.firestore;
    for (var i = 0; i < snap.docs.length; i += 450) {
      final batch = db.batch();
      for (final d in snap.docs.skip(i).take(450)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }
}

/// Szűrés: csak azok a dokumentumok, amelyek [field] tömbje tartalmazza
/// [value]-t (pl. a tagok között a felhasználó).
QueryBuilder whereContains(String field, Object value) =>
    (q) => q.where(field, arrayContains: value);
