import 'package:firebase_kit/firebase_kit.dart';

import '../../tasks/domain/task_attachment.dart';
import '../domain/release.dart';

/// Release-ek tárolása a közös `releases` kollekcióban. Az `access` a
/// projekt tagjainak másolata (a szerver tartja karban tagságváltáskor,
/// mint a feladatoknál és jegyzeteknél). Írni csak fizetős (Pro / Team)
/// projektben lehet, ezt a Firestore szabályok ellenőrzik.
class ReleasesRepository {
  ReleasesRepository(UserScopedStore store, {this._members})
    : _uid = store.uid {
    _col = store.rootCollection<Release>(
      'releases',
      fromFirestore: _decode,
      toFirestore: _to,
    );
  }

  final String _uid;
  final List<String>? Function(String projectId)? _members;
  late final TypedCollection<Release> _col;

  late final QueryBuilder _mine = whereContains('access', _uid);

  List<String> _accessFor(String projectId) =>
      _members?.call(projectId) ?? [_uid];

  String newId() => _col.newId();

  /// A projekt release-ei céldátum szerint.
  Stream<List<Release>> watchByProject(String projectId) => _col
      .watchAll(query: (q) => _mine(q).where('projectId', isEqualTo: projectId))
      .map((l) => [...l]..sort(Release.compare));

  /// Az összes látható release (az összesített roadmaphez).
  Stream<List<Release>> watchAll() =>
      _col.watchAll(query: _mine).map((l) => [...l]..sort(Release.compare));

  Stream<Release?> watchOne(String id) => _col.watch(id);

  Future<void> create(Release r) => _col.set(r.id, r);

  /// Mentés (az adatlapról). A kiadás időpontja az állapotváltáskor kerül
  /// beállításra / törlésre.
  Future<void> save(Release r, {Release? previous}) => _col.update(r.id, {
    ..._fields(r),
    if (previous != null && previous.status != r.status)
      'releasedAt': r.isReleased ? FirestoreConverters.serverTimestamp : null,
    'access': _accessFor(r.projectId),
    'updatedBy': _uid,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// Csak az állapot változik (pl. a release nézet menüjéből).
  Future<void> setStatus(Release r, ReleaseStatus status) => _col.update(r.id, {
    'status': status.name,
    'releasedAt': status == ReleaseStatus.released
        ? FirestoreConverters.serverTimestamp
        : null,
    'updatedBy': _uid,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  Future<void> delete(String id) => _col.delete(id);

  static Map<String, Object?> _fields(Release r) => {
    'projectId': r.projectId,
    'name': r.name,
    'status': r.status.name,
    'startDate': FirestoreConverters.fromDateTime(r.startDate),
    'targetDate': FirestoreConverters.fromDateTime(r.targetDate),
    'colorValue': r.colorValue,
    'notes': r.notes,
    'notesDelta': r.notesDelta,
    'attachments': [for (final a in r.attachments) a.toMap()],
  };

  static Release _decode(String id, Map<String, dynamic> d) => Release(
    id: id,
    projectId: d['projectId'] as String? ?? '',
    name: d['name'] as String? ?? '',
    status: ReleaseStatus.parse(d['status']),
    startDate: FirestoreConverters.toDateTime(d['startDate']),
    targetDate: FirestoreConverters.toDateTime(d['targetDate']),
    colorValue: (d['colorValue'] as num?)?.toInt(),
    notes: d['notes'] as String? ?? '',
    notesDelta: d['notesDelta'] as String?,
    attachments: TaskAttachment.listFrom(d['attachments']),
    releasedAt: FirestoreConverters.toDateTime(d['releasedAt']),
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
    updatedAt: FirestoreConverters.toDateTime(d['updatedAt']),
  );

  Map<String, dynamic> _to(Release r) => {
    ..._fields(r),
    'access': _accessFor(r.projectId),
    'releasedAt': r.isReleased ? FirestoreConverters.serverTimestamp : null,
    'createdBy': _uid,
    'updatedBy': _uid,
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
  };
}
