import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';

import '../domain/recurrence.dart';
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

  /// Kész állapot beállítása. Ütemezett feladat teljesítésekor létrejön a
  /// következő előfordulás (új feladat a következő határidővel, kipipálatlan
  /// részfeladatokkal); a pipa visszavonásakor ez törlődik, ha még nincs
  /// kész.
  Future<void> setDone(TodoTask task, bool done, {DateTime? now}) async {
    final rule = task.recurrence;
    String? nextId = task.nextId;
    if (done && rule != null && nextId == null) {
      nextId = newId();
      final next = TodoTask(
        id: nextId,
        projectId: task.projectId,
        listId: task.listId,
        title: task.title,
        notes: task.notes,
        notesDelta: task.notesDelta,
        isUrgent: task.isUrgent,
        dueDate: rule.nextDue(task.dueDate, now ?? DateTime.now()),
        hasDueTime: task.hasDueTime,
        tags: task.tags,
        subtasks: [for (final s in task.subtasks) s.copyWith(isDone: false)],
        recurrence: rule,
      );
      unawaited(_col.set(nextId, next));
    } else if (!done && nextId != null) {
      final next = await _col.get(nextId);
      if (next != null && !next.isDone) unawaited(_col.delete(nextId));
      nextId = null;
    }
    await _col.update(task.id, {
      'isDone': done,
      'completedAt': done ? FirestoreConverters.serverTimestamp : null,
      'nextId': nextId,
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
  }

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
    'isUrgent': t.isUrgent,
    'recurrence': t.recurrence?.toMap(),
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
    // Régi adatok: a kritikus/magas prioritás sürgősnek számít.
    isUrgent:
        d['isUrgent'] as bool? ??
        const {'critical', 'high'}.contains(d['priority']),
    recurrence: Recurrence.fromMap(d['recurrence']),
    nextId: d['nextId'] as String?,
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
