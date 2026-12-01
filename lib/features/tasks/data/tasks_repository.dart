import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_kit/firebase_kit.dart';

import '../../../core/crypto/folder_crypto.dart';
import '../domain/recurrence.dart';
import '../domain/reminder.dart';
import '../domain/subtask.dart';
import '../domain/todo_task.dart';

/// Feladatok tárolása: `users/{uid}/tasks`. A részfeladatok a feladat
/// dokumentumában vannak, így egy feladat mindig atomikusan frissül.
///
/// Titkosított (zárolt) mappában a feladat érzékeny mezői (cím, jegyzet,
/// címkék, részfeladatok) a mappakulccsal titkosítva, az `enc` mezőben
/// vannak; a határidő, emlékeztető és állapot olvasható marad (a szerver
/// ezek alapján küldi az emlékeztetőt, a feladat címe nélkül).
class TasksRepository {
  TasksRepository(
    UserScopedStore store, {
    this.keys = const {},
    this.encryptedLists = const {},
  }) {
    _col = store.collection<TodoTask>(
      'tasks',
      fromFirestore: _from,
      toFirestore: _to,
    );
  }

  /// A feloldott mappák kulcsai.
  final Map<String, Uint8List> keys;

  /// A titkosított mappák: ide csak titkosítva írunk.
  final Set<String> encryptedLists;

  late final TypedCollection<TodoTask> _col;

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
          ..._sealedFields(task),
          'updatedAt': FirestoreConverters.serverTimestamp,
        });

  /// Áthelyezés a projekt egy állapotába (board): a kész állapotba téve
  /// kipipálja, onnan kivéve visszanyitja a feladatot.
  Future<void> moveToState(
    TodoTask task,
    String stateId, {
    required bool isDoneState,
  }) async {
    if (isDoneState) {
      if (!task.isDone) await setDone(task, true);
      return;
    }
    await _col.update(task.id, {
      'stateId': stateId,
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
    if (task.isDone) {
      await setDone(task.copyWith(stateId: () => stateId), false);
    }
  }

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
        reminder: task.reminder,
        type: task.type,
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
      'remindAt': FirestoreConverters.fromDateTime(
        task.copyWith(isDone: done).remindAt,
      ),
      'reminderSent': _reminderSettled(task.copyWith(isDone: done).remindAt),
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
  }

  /// A részfeladatok frissítése (titkosított mappában az egész érzékeny
  /// rész újra titkosítva).
  Future<void> updateSubtasks(TodoTask task, List<Subtask> subtasks) {
    final updated = task.copyWith(subtasks: subtasks);
    final sealed = _sealedFields(updated);
    return _col.update(task.id, {
      'subtasks': sealed['subtasks'],
      'enc': sealed['enc'],
      'subtaskDoneAt': FirestoreConverters.fromDateTime(
        _lastSubtaskDone(subtasks),
      ),
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
  }

  /// Egy részfeladat kipipálása / visszavonása (pl. a listából).
  Future<void> setSubtaskDone(TodoTask task, String subtaskId, bool done) =>
      updateSubtasks(task, [
        for (final s in task.subtasks)
          s.id == subtaskId ? s.copyWith(isDone: done) : s,
      ]);

  /// Feladatok, amelyekben az adott időpont óta pipáltak ki részfeladatot.
  Stream<List<TodoTask>> watchSubtasksDoneSince(DateTime since) =>
      _col.watchAll(
        query: (q) => q.where(
          'subtaskDoneAt',
          isGreaterThanOrEqualTo: FirestoreConverters.fromDateTime(since),
        ),
      );

  static DateTime? _lastSubtaskDone(List<Subtask> subtasks) {
    DateTime? last;
    for (final s in subtasks) {
      final at = s.completedAt;
      if (s.isDone && at != null && (last == null || at.isAfter(last))) {
        last = at;
      }
    }
    return last;
  }

  Future<void> delete(String id) => _col.delete(id);

  Future<TodoTask?> get(String id) => _col.get(id);

  Stream<TodoTask?> watchOne(String id) => _col.watch(id);

  /// A mappa feladatainak újraírása: [key] megadásával titkosítva, nélküle
  /// nyílt szöveggel (a mappa zárolásakor, illetve a zár kikapcsolásakor).
  Future<void> rewriteList(
    String listId,
    List<TodoTask> tasks, {
    Uint8List? key,
  }) async {
    for (final t in tasks.where((t) => t.listId == listId)) {
      await _col.update(t.id, {
        ...(key == null ? _plainFields(t) : _sealWith(t, key)),
        'updatedAt': FirestoreConverters.serverTimestamp,
      });
    }
  }

  Future<void> deleteByList(String listId) =>
      _col.deleteWhere((q) => q.where('listId', isEqualTo: listId));

  /// Nincs mit küldeni: nincs emlékeztető, vagy az ideje már elmúlt.
  static bool _reminderSettled(DateTime? remindAt) =>
      remindAt == null || !remindAt.isAfter(DateTime.now());

  static String _aad(TodoTask t) => 'task:${t.listId}:${t.id}';

  /// A mezők a mappa szerint: titkosított mappában titkosítva.
  Map<String, Object?> _sealedFields(TodoTask t) {
    if (!encryptedLists.contains(t.listId)) return _plainFields(t);
    final key = keys[t.listId];
    // Zárolt (nem feloldott) titkosított mappába nem írunk nyílt szöveget.
    if (key == null) throw StateError('folder-locked');
    return _sealWith(t, key);
  }

  static Map<String, Object?> _sealWith(TodoTask t, Uint8List key) {
    final plain = _plainFields(t);
    final secret = {
      'title': t.title,
      'notes': t.notes,
      'notesDelta': t.notesDelta,
      'tags': t.tags,
      'subtasks': [
        for (final s in t.subtasks)
          {
            'id': s.id,
            'title': s.title,
            'isDone': s.isDone,
            'completedAt': s.completedAt?.millisecondsSinceEpoch,
          },
      ],
    };
    final sealed = FolderCrypto.seal(
      key,
      utf8.encode(jsonEncode(secret)),
      aad: _aad(t),
    );
    return {
      ...plain,
      'title': '',
      'notes': '',
      'notesDelta': null,
      'tags': const <String>[],
      'subtasks': const <Object>[],
      'enc': sealed.toMap(),
    };
  }

  static Map<String, Object?> _plainFields(TodoTask t) => {
    ..._fields(t),
    'enc': null,
  };

  static Map<String, Object?> _fields(TodoTask t) => {
    'projectId': t.projectId,
    'listId': t.listId,
    'title': t.title,
    'notes': t.notes,
    'notesDelta': t.notesDelta,
    'isDone': t.isDone,
    'isUrgent': t.isUrgent,
    'type': t.type.name,
    'stateId': t.stateId,
    'recurrence': t.recurrence?.toMap(),
    'reminder': t.reminder?.toMap(),
    // A szerver (Cloud Function) ez alapján küldi a push értesítést. Csak
    // jövőbeli időpont élesedik újra, így egy már kiküldött emlékeztető
    // nem megy ki újra, ha később szerkesztjük a feladatot.
    'remindAt': FirestoreConverters.fromDateTime(t.remindAt),
    'reminderSent': _reminderSettled(t.remindAt),
    'dueDate': FirestoreConverters.fromDateTime(t.dueDate),
    'hasDueTime': t.hasDueTime,
    'tags': t.tags,
    'subtasks': t.subtasks.map(_subtaskTo).toList(),
    'subtaskDoneAt': FirestoreConverters.fromDateTime(
      _lastSubtaskDone(t.subtasks),
    ),
  };

  static Map<String, dynamic> _subtaskTo(Subtask s) => {
    'id': s.id,
    'title': s.title,
    'isDone': s.isDone,
    'completedAt': FirestoreConverters.fromDateTime(s.completedAt),
  };

  TodoTask _from(String id, Map<String, dynamic> d) {
    final task = _decode(id, d);
    final sealed = Sealed.fromMap(d['enc']);
    if (sealed == null) return task;
    final key = keys[task.listId];
    final plain = key == null
        ? null
        : FolderCrypto.open(key, sealed, aad: _aad(task));
    // Zárolva (vagy hibás kulccsal) üres marad; a zárolt mappák feladatai
    // úgysem látszanak.
    if (plain == null) return task;
    final m = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
    return task.copyWith(
      title: m['title'] as String? ?? '',
      notes: m['notes'] as String? ?? '',
      notesDelta: () => m['notesDelta'] as String?,
      tags: [for (final t in (m['tags'] as List? ?? const [])) '$t'],
      subtasks: [
        for (final s in (m['subtasks'] as List? ?? const []))
          if (s is Map)
            Subtask(
              id: s['id'] as String? ?? '',
              title: s['title'] as String? ?? '',
              isDone: s['isDone'] as bool? ?? false,
              completedAt: s['completedAt'] is int
                  ? DateTime.fromMillisecondsSinceEpoch(s['completedAt'] as int)
                  : null,
            ),
      ],
    );
  }

  static TodoTask _decode(String id, Map<String, dynamic> d) => TodoTask(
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
    reminder: Reminder.fromMap(d['reminder']),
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
            completedAt: FirestoreConverters.toDateTime(m['completedAt']),
          ),
        )
        .toList(),
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
    completedAt: FirestoreConverters.toDateTime(d['completedAt']),
    updatedAt: FirestoreConverters.toDateTime(d['updatedAt']),
    type: TaskType.parse(d['type']),
    stateId: d['stateId'] as String?,
  );

  Map<String, dynamic> _to(TodoTask t) => {
    ..._sealedFields(t),
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
    'completedAt': null,
  };
}
