import 'package:firebase_kit/firebase_kit.dart';

import '../domain/priority.dart';
import '../domain/subtask.dart';
import '../domain/todo_task.dart';

/// Feladatok tárolása: `users/{uid}/tasks`. A részfeladatok a feladat
/// dokumentumában vannak, így egy feladat mindig atomikusan frissül.
class TasksRepository {
  TasksRepository(UserScopedStore store)
    : _col = store.collection<TodoTask>(
        'tasks',
        fromFirestore: _from,
        toFirestore: _to,
      );

  final TypedCollection<TodoTask> _col;

  String newId() => _col.newId();

  Stream<List<TodoTask>> watchByList(String listId) =>
      _col.watchAll(query: (q) => q.where('listId', isEqualTo: listId));

  /// A projekt közvetlen (mappán kívüli) feladatai.
  Stream<List<TodoTask>> watchDirectInProject(String projectId) => _col
      .watchAll(query: (q) => q.where('projectId', isEqualTo: projectId))
      .map((tasks) => tasks.where((t) => t.listId.isEmpty).toList());

  /// A projekt nélküli (gyors listás) feladatok.
  Stream<List<TodoTask>> watchQuick() =>
      _col.watchAll(query: (q) => q.where('projectId', isEqualTo: ''));

  /// Az összes nyitott feladat (a nyitólap nézeteihez).
  Stream<List<TodoTask>> watchOpen() =>
      _col.watchAll(query: (q) => q.where('isDone', isEqualTo: false));

  /// Minden feladat (kereséshez, címkefelhőhöz).
  Stream<List<TodoTask>> watchAll() => _col.watchAll();

  /// Az adott időpont óta elvégzett feladatok (napi célhoz).
  Stream<List<TodoTask>> watchCompletedSince(DateTime since) => _col.watchAll(
    query: (q) => q.where(
      'completedAt',
      isGreaterThanOrEqualTo: FirestoreConverters.fromDateTime(since),
    ),
  );

  Future<void> save(TodoTask task, {bool isNew = false}) => isNew
      ? _col.set(task.id, task)
      : _col.update(task.id, {
          ..._fields(task),
          'updatedAt': FirestoreConverters.serverTimestamp,
        });

  Future<void> setDone(TodoTask task, bool done) => _col.update(task.id, {
    'isDone': done,
    'completedAt': done ? FirestoreConverters.serverTimestamp : null,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  Future<void> updateSubtasks(String taskId, List<Subtask> subtasks) =>
      _col.update(taskId, {
        'subtasks': subtasks.map(_subtaskTo).toList(),
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  Future<void> delete(String id) => _col.delete(id);

  Future<void> deleteByList(String listId) =>
      _col.deleteWhere((q) => q.where('listId', isEqualTo: listId));

  static Map<String, Object?> _fields(TodoTask t) => {
    'projectId': t.projectId,
    'listId': t.listId,
    'title': t.title,
    'notes': t.notes,
    'notesDelta': t.notesDelta,
    'isDone': t.isDone,
    'priority': t.priority.name,
    'dueDate': FirestoreConverters.fromDateTime(t.dueDate),
    'hasDueTime': t.hasDueTime,
    'tags': t.tags,
    'subtasks': t.subtasks.map(_subtaskTo).toList(),
  };

  static Map<String, dynamic> _subtaskTo(Subtask s) => {
    'id': s.id,
    'title': s.title,
    'isDone': s.isDone,
  };

  static TodoTask _from(String id, Map<String, dynamic> d) => TodoTask(
    id: id,
    projectId: d['projectId'] as String? ?? '',
    listId: d['listId'] as String? ?? '',
    title: d['title'] as String? ?? '',
    notes: d['notes'] as String? ?? '',
    notesDelta: d['notesDelta'] as String?,
    isDone: d['isDone'] as bool? ?? false,
    priority: Priority.fromName(d['priority']),
    dueDate: FirestoreConverters.toDateTime(d['dueDate']),
    hasDueTime: d['hasDueTime'] as bool? ?? false,
    tags: FirestoreConverters.toStringList(d['tags']),
    subtasks: FirestoreConverters.toMapList(d['subtasks'])
        .map(
          (m) => Subtask(
            id: m['id'] as String? ?? '',
            title: m['title'] as String? ?? '',
            isDone: m['isDone'] as bool? ?? false,
          ),
        )
        .toList(),
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
    completedAt: FirestoreConverters.toDateTime(d['completedAt']),
  );

  static Map<String, dynamic> _to(TodoTask t) => {
    ..._fields(t),
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
    'completedAt': null,
  };
}
