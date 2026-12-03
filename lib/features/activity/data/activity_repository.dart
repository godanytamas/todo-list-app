import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';

import '../domain/activity_entry.dart';

/// A projektek tevékenységnaplója: `projects/{projectId}/activity`. A
/// tagok írják (mindig a saját nevükben), és a projekt minden tagja látja.
class ActivityRepository {
  ActivityRepository(this._store);

  final UserScopedStore _store;

  String get uid => _store.uid;

  TypedCollection<ActivityEntry> _col(String projectId) =>
      _store.rootCollection<ActivityEntry>(
        'projects/$projectId/activity',
        fromFirestore: _from,
        toFirestore: _to,
      );

  /// A legutóbbi bejegyzések, a legfrissebb elöl.
  Stream<List<ActivityEntry>> watch(String projectId, {int limit = 50}) =>
      _col(projectId).watchAll(
        query: (q) => q.orderBy('createdAt', descending: true).limit(limit),
      );

  /// Egy feladat bejegyzései, a legfrissebb elöl. (Csak egyenlőségi
  /// szűrő, így nem kell hozzá összetett index; a rendezés itt történik.)
  Stream<List<ActivityEntry>> watchTask(String projectId, String taskId) =>
      _col(projectId)
          .watchAll(query: (q) => q.where('taskId', isEqualTo: taskId))
          .map((list) {
            final now = DateTime.now();
            return [...list]..sort(
              (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now),
            );
          });

  /// Bejegyzés a projekt naplójába (gyors listás feladatnál nincs napló).
  /// A hibát elnyeli: a napló nem akadályozhatja a műveletet.
  void log(
    String projectId,
    ActivityAction action, {
    String? taskId,
    String? noteId,
    String title = '',
    String? detail,
  }) {
    if (projectId.isEmpty) return;
    final col = _col(projectId);
    final id = col.newId();
    unawaited(
      col
          .set(
            id,
            ActivityEntry(
              id: id,
              actorId: uid,
              action: action,
              taskId: taskId,
              noteId: noteId,
              title: title,
              detail: detail,
            ),
          )
          .catchError((Object _) {}),
    );
  }

  static ActivityEntry _from(String id, Map<String, dynamic> d) =>
      ActivityEntry(
        id: id,
        actorId: d['actorId'] as String? ?? '',
        action: ActivityAction.parse(d['action']),
        taskId: d['taskId'] as String?,
        noteId: d['noteId'] as String?,
        title: d['title'] as String? ?? '',
        detail: d['detail'] as String?,
        createdAt: FirestoreConverters.toDateTime(d['createdAt']),
      );

  static Map<String, dynamic> _to(ActivityEntry e) => {
    'actorId': e.actorId,
    'action': e.action.name,
    'taskId': e.taskId,
    'noteId': e.noteId,
    'title': e.title,
    'detail': e.detail,
    'createdAt': FirestoreConverters.serverTimestamp,
  };
}
