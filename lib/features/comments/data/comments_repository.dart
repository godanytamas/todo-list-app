import 'package:firebase_kit/firebase_kit.dart';

import '../domain/task_comment.dart';

/// Megjegyzések a feladatokon: `tasks/{taskId}/comments`. A feladat minden
/// résztvevője olvashatja és írhatja; törölni csak a sajátját lehet.
class CommentsRepository {
  CommentsRepository(this._store);

  final UserScopedStore _store;

  String get uid => _store.uid;

  TypedCollection<TaskComment> _col(String taskId) =>
      _store.rootCollection<TaskComment>(
        'tasks/$taskId/comments',
        fromFirestore: _from,
        toFirestore: _to,
      );

  /// A feladat megjegyzései időrendben.
  Stream<List<TaskComment>> watch(String taskId) =>
      _col(taskId).watchAll(query: (q) => q.orderBy('createdAt'));

  Future<void> add(
    String taskId, {
    required String text,
    String? content,
    List<String> mentions = const [],
    String? parentId,
  }) {
    final col = _col(taskId);
    final id = col.newId();
    return col.set(
      id,
      TaskComment(
        id: id,
        authorId: uid,
        text: text,
        content: content,
        mentions: mentions,
        parentId: parentId,
      ),
    );
  }

  Future<void> delete(String taskId, String id) => _col(taskId).delete(id);

  /// Kitűzés / a kitűzés megszüntetése (bármelyik résztvevő).
  Future<void> setPinned(String taskId, String id, bool pinned) =>
      _col(taskId).update(id, {'pinned': pinned});

  static TaskComment _from(String id, Map<String, dynamic> d) => TaskComment(
    id: id,
    authorId: d['authorId'] as String? ?? '',
    text: d['text'] as String? ?? '',
    content: d['content'] as String?,
    mentions: FirestoreConverters.toStringList(d['mentions']),
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
    pinned: d['pinned'] as bool? ?? false,
    parentId: d['parentId'] as String?,
  );

  static Map<String, dynamic> _to(TaskComment c) => {
    'authorId': c.authorId,
    'text': c.text,
    if (c.content != null) 'content': c.content,
    'mentions': c.mentions,
    if (c.parentId != null) 'parentId': c.parentId,
    'createdAt': FirestoreConverters.serverTimestamp,
  };
}
