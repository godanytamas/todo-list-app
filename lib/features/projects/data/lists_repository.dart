import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';

import '../domain/folder_lock.dart';
import '../domain/project_list.dart';

/// Listák tárolása: `users/{uid}/lists` (a `projectId` mező köti a
/// projekthez). A lapos szerkezet egyszerű, index nélküli lekérdezést ad.
class ListsRepository {
  ListsRepository(UserScopedStore store)
    : _col = store.collection<ProjectList>(
        'lists',
        fromFirestore: _from,
        toFirestore: _to,
      );

  final TypedCollection<ProjectList> _col;

  Stream<List<ProjectList>> watchAll() => _col.watchAll();

  Stream<List<ProjectList>> watchByProject(String projectId) => _col
      .watchAll(query: (q) => q.where('projectId', isEqualTo: projectId))
      .map(_sorted);

  String create({required String projectId, required String name}) {
    final id = _col.newId();
    unawaited(
      _col.set(id, ProjectList(id: id, projectId: projectId, name: name)),
    );
    return id;
  }

  Future<void> rename(String id, String name) => _col.update(id, {
    'name': name,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  Future<void> delete(String id) => _col.delete(id);

  Future<void> setArchived(String id, bool archived) => _col.update(id, {
    'archived': archived,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// Jelszavas zár beállítása, cseréje vagy (null) eltávolítása.
  Future<void> setLock(String id, FolderLock? lock) => _col.update(id, {
    'lock': lock?.toMap(),
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  static List<ProjectList> _sorted(List<ProjectList> lists) {
    final copy = [...lists];
    copy.sort((a, b) {
      final ad = a.createdAt, bd = b.createdAt;
      if (ad == null || bd == null) return ad == null ? 1 : -1;
      return ad.compareTo(bd);
    });
    return copy;
  }

  static ProjectList _from(String id, Map<String, dynamic> d) => ProjectList(
    id: id,
    projectId: d['projectId'] as String? ?? '',
    name: d['name'] as String? ?? '',
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
    updatedAt: FirestoreConverters.toDateTime(d['updatedAt']),
    lock: FolderLock.fromMap(d['lock']),
    archived: d['archived'] as bool? ?? false,
  );

  static Map<String, dynamic> _to(ProjectList l) => {
    'projectId': l.projectId,
    'name': l.name,
    'archived': l.archived,
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
  };
}
