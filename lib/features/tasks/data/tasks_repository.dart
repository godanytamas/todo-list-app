import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';

import '../domain/recurrence.dart';
import '../domain/reminder.dart';
import '../domain/subtask.dart';
import '../domain/task_attachment.dart';
import '../domain/todo_task.dart';
import 'task_sync.dart';
import '../../timetracking/domain/time_entry.dart';
import '../../activity/data/activity_repository.dart';
import '../../activity/domain/activity_entry.dart';

/// A projekt tagjai (a feladat `access` mezőjéhez); null, ha a projekt nem
/// ismert.
typedef ProjectMembers = List<String>? Function(String projectId);

/// Feladatok tárolása: a közös `tasks` kollekcióban. Az `access` mező
/// mondja meg, kik látják: gyors listás feladatnál csak a létrehozó,
/// projektnél a projekt tagjai. A részfeladatok a feladat dokumentumában
/// vannak, így egy feladat mindig atomikusan frissül.
class TasksRepository {
  TasksRepository(
    UserScopedStore store, {
    this._members,
    this._activity,
    this._sync,
  }) : _uid = store.uid {
    _col = store.rootCollection<TodoTask>(
      'tasks',
      fromFirestore: _decode,
      toFirestore: _to,
    );
  }

  final String _uid;

  /// A projekt tevékenységnaplója (null: nincs napló, pl. tesztben).
  final ActivityRepository? _activity;
  final ProjectMembers? _members;

  /// A közös írások bélyegzése az ütközésfelismeréshez (null: tesztben).
  final SyncWriter? _sync;
  late final TypedCollection<TodoTask> _col;

  /// Csak a nekem látható feladatok.
  late final QueryBuilder _mine = whereContains('access', _uid);

  /// Kik láthatják a feladatot (a projekt tagjai, illetve csak én).
  List<String> accessFor(String projectId) {
    if (projectId.isEmpty) return [_uid];
    return _members?.call(projectId) ?? [_uid];
  }

  String newId() => _col.newId();

  /// A projekt feladatai.
  Stream<List<TodoTask>> watchByProject(String projectId) => _col.watchAll(
    query: (q) => _mine(q).where('projectId', isEqualTo: projectId),
  );

  /// A projekt nélküli (gyors listás) feladatok.
  Stream<List<TodoTask>> watchQuick() =>
      _col.watchAll(query: (q) => _mine(q).where('projectId', isEqualTo: ''));

  /// Az összes nyitott feladat (a nyitólap nézeteihez).
  Stream<List<TodoTask>> watchOpen() =>
      _col.watchAll(query: (q) => _mine(q).where('isDone', isEqualTo: false));

  /// Minden feladat (kereséshez, címkefelhőhöz).
  Stream<List<TodoTask>> watchAll() => _col.watchAll(query: _mine);

  /// Az adott időpont óta általam elvégzett feladatok (napi célhoz).
  Stream<List<TodoTask>> watchCompletedSince(DateTime since) => _col
      .watchAll(
        query: (q) => _mine(q).where(
          'completedAt',
          isGreaterThanOrEqualTo: FirestoreConverters.fromDateTime(since),
        ),
      )
      .map(
        (list) => [
          for (final t in list)
            if (t.completedBy == null || t.completedBy == _uid) t,
        ],
      );

  /// Mentés. A [previous] (a szerkesztés előtti állapot) alapján kerül a
  /// projekt naplójába, mi változott (pl. felelős, cím).
  ///
  /// A [previous] megadásakor csak a ténylegesen megváltozott mezőcsoportok
  /// íródnak (lásd [TaskSync]), így ha közben (vagy offline) valaki más a
  /// feladat egy másik részét módosította, az nem vész el.
  Future<void> save(TodoTask task, {bool isNew = false, TodoTask? previous}) {
    _logSave(task, isNew: isNew, previous: previous);
    if (isNew) return _col.set(task.id, task);
    final all = _fields(task);
    Map<String, Object?> fields = all;
    var stamps = const <String, Object?>{};
    if (previous != null) {
      final base = TaskSync.groups(previous);
      final next = TaskSync.groups(task);
      final changed = FieldSync.changed(base, next);
      if (previous.projectId == task.projectId) {
        if (changed.isEmpty) return Future.value();
        fields = {
          for (final g in changed)
            for (final f in TaskSync.fieldsOf[g]!) f: all[f],
        };
      }
      stamps = _stamp(task.id, base, next, changed);
    }
    return _col.update(task.id, {
      ...fields,
      ...stamps,
      'projectId': task.projectId,
      'access': accessFor(task.projectId),
      'updatedBy': _uid,
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
  }

  Map<String, Object?> _stamp(
    String id,
    Map<String, Object?> base,
    Map<String, Object?> next,
    Iterable<String> groups,
  ) =>
      _sync?.stamp(
        TaskSync.collection,
        id,
        base: base,
        next: next,
        groups: groups,
      ) ??
      const {};

  /// A mentés előtt: azok a mezőcsoportok, amelyeket én is módosítottam
  /// ([previous] → [task]), de közben (a helyi adatok szerint) más is,
  /// eltérő értékre. A második érték a feladat jelenlegi állapota.
  Future<(Set<String>, TodoTask?)> conflictsBeforeSave(
    TodoTask task,
    TodoTask previous,
  ) async {
    Map<String, dynamic>? data;
    try {
      data = await _col.getCachedData(task.id);
    } catch (_) {
      return (const <String>{}, null);
    }
    if (data == null) return (const <String>{}, null);
    final current = _decode(task.id, data);
    final stamps = FieldStamp.allOf(data);
    final base = TaskSync.groups(previous);
    final mine = TaskSync.groups(task);
    final theirs = TaskSync.groups(current);
    return (
      {
        for (final g in FieldSync.changed(base, mine))
          if (!FieldSync.same(base[g], theirs[g]) &&
              !FieldSync.same(mine[g], theirs[g]) &&
              // A saját (pl. azonnal mentett) változásunk nem ütközés.
              stamps[g]?.writer != _sync?.writer)
            g,
      },
      current,
    );
  }

  /// Nyers dokumentumadatból feladat (az ütközésfelismeréshez).
  static TodoTask fromData(String id, Map<String, dynamic> data) =>
      _decode(id, data);

  void _log(TodoTask t, ActivityAction action, {String? detail}) => _activity
      ?.log(t.projectId, action, taskId: t.id, title: t.title, detail: detail);

  void _logSave(TodoTask t, {required bool isNew, TodoTask? previous}) {
    if (_activity == null || t.projectId.isEmpty) return;
    if (isNew || previous == null || previous.projectId != t.projectId) {
      _log(t, ActivityAction.taskCreated);
      return;
    }
    var specific = false;
    if (previous.assigneeId != t.assigneeId) {
      specific = true;
      final a = t.assigneeId;
      _log(
        t,
        a == null ? ActivityAction.taskUnassigned : ActivityAction.taskAssigned,
        detail: a ?? previous.assigneeId,
      );
    }
    if (previous.title != t.title) {
      specific = true;
      _log(t, ActivityAction.taskRenamed, detail: previous.title);
    }
    if (previous.stateId != t.stateId && !t.isDone && t.stateId != null) {
      specific = true;
      _log(t, ActivityAction.taskStateChanged, detail: t.stateId);
    }
    // A kész állapot változását a setDone naplózza.
    if (!specific && previous.isDone == t.isDone) {
      _log(t, ActivityAction.taskUpdated);
    }
  }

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
      ..._stamp(
        task.id,
        TaskSync.groups(task),
        TaskSync.groups(task.copyWith(stateId: () => stateId)),
        const [TaskSync.status],
      ),
      'updatedBy': _uid,
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
    if (!task.isDone) {
      _log(task, ActivityAction.taskStateChanged, detail: stateId);
    }
    if (task.isDone) {
      await setDone(task.copyWith(stateId: () => stateId), false);
    }
  }

  /// Áthelyezés egy release-be (null: vissza a Backlogba), azonnal (pl.
  /// a release nézetben húzva). Csak a `releaseId` mező íródik.
  Future<void> setRelease(TodoTask task, String? releaseId) async {
    if (task.projectId.isEmpty || task.releaseId == releaseId) return;
    await _col.update(task.id, {
      'releaseId': releaseId,
      ..._stamp(
        task.id,
        TaskSync.groups(task),
        TaskSync.groups(task.copyWith(releaseId: () => releaseId)),
        const [TaskSync.release],
      ),
      'updatedBy': _uid,
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
  }

  /// Kész állapot beállítása. Ütemezett feladat teljesítésekor létrejön a
  /// következő előfordulás (új feladat a következő határidővel, kipipálatlan
  /// részfeladatokkal); a pipa visszavonásakor ez törlődik, ha még nincs
  /// kész.
  ///
  /// [closed]: lezárás elkészülés nélkül (már nem releváns).
  Future<void> setDone(
    TodoTask task,
    bool done, {
    DateTime? now,
    bool closed = false,
  }) async {
    final rule = task.recurrence;
    String? nextId = task.nextId;
    if (done && rule != null && nextId == null) {
      nextId = newId();
      final next = TodoTask(
        id: nextId,
        projectId: task.projectId,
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
      'closed': done && closed,
      'completedAt': done ? FirestoreConverters.serverTimestamp : null,
      'completedBy': done ? _uid : null,
      'nextId': nextId,
      'remindAt': FirestoreConverters.fromDateTime(
        task.copyWith(isDone: done).remindAt,
      ),
      'reminderSent': _reminderSettled(task.copyWith(isDone: done).remindAt),
      ..._stamp(
        task.id,
        TaskSync.groups(task),
        TaskSync.groups(task.copyWith(isDone: done, isClosed: closed)),
        const [TaskSync.status],
      ),
      'updatedBy': _uid,
      'updatedAt': FirestoreConverters.serverTimestamp,
    });
    // A hívók csak tényleges változáskor hívják.
    _log(
      task,
      !done
          ? ActivityAction.taskReopened
          : closed
          ? ActivityAction.taskClosed
          : ActivityAction.taskCompleted,
    );
  }

  /// A részfeladatok frissítése.
  Future<void> updateSubtasks(TodoTask task, List<Subtask> subtasks) {
    final updated = task.copyWith(subtasks: subtasks);
    return _col.update(task.id, {
      'subtasks': updated.subtasks.map(_subtaskTo).toList(),
      'subtaskDoneAt': FirestoreConverters.fromDateTime(
        _lastSubtaskDone(subtasks),
      ),
      ..._stamp(
        task.id,
        TaskSync.groups(task),
        TaskSync.groups(updated),
        const [TaskSync.subtasks],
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
        query: (q) => _mine(q).where(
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

  /// Törlés; a [task] megadásával a projekt naplójába is bekerül.
  Future<void> delete(String id, {TodoTask? task}) {
    if (task != null) _log(task, ActivityAction.taskDeleted);
    return _col.delete(id);
  }

  /// A feladat, vagy null, ha nincs (már) hozzáférésem (pl. kiléptem a
  /// projektből).
  Future<TodoTask?> get(String id) async {
    try {
      return await _col.get(id);
    } catch (_) {
      return null;
    }
  }

  Stream<TodoTask?> watchOne(String id) => _col.watch(id);

  /// Nincs mit küldeni: nincs emlékeztető, vagy az ideje már elmúlt.
  static bool _reminderSettled(DateTime? remindAt) =>
      remindAt == null || !remindAt.isAfter(DateTime.now());

  static Map<String, Object?> _fields(TodoTask t) => {
    'projectId': t.projectId,
    'title': t.title,
    'notes': t.notes,
    'notesDelta': t.notesDelta,
    'isDone': t.isDone,
    'closed': t.isDone && t.isClosed,
    'isUrgent': t.isUrgent,
    'type': t.type.name,
    'stateId': t.stateId,
    // Gyors listán nincs felelős.
    'assigneeId': t.projectId.isEmpty ? null : t.assigneeId,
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
    'attachments': [for (final a in t.attachments) a.toMap()],
    // Gyors listán nincs release.
    'releaseId': t.projectId.isEmpty ? null : t.releaseId,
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

  static TodoTask _decode(String id, Map<String, dynamic> d) => TodoTask(
    id: id,
    projectId: d['projectId'] as String? ?? '',
    title: d['title'] as String? ?? '',
    notes: d['notes'] as String? ?? '',
    notesDelta: d['notesDelta'] as String?,
    isDone: d['isDone'] as bool? ?? false,
    isClosed:
        (d['isDone'] as bool? ?? false) && (d['closed'] as bool? ?? false),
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
    attachments: TaskAttachment.listFrom(d['attachments']),
    completedBy: d['completedBy'] as String?,
    assigneeId: d['assigneeId'] as String?,
    updatedBy: d['updatedBy'] as String?,
    timeEntries: TimeEntry.listFrom(d['timeEntries']),
    releaseId: d['releaseId'] as String?,
  );

  Map<String, dynamic> _to(TodoTask t) => {
    ..._fields(t),
    'access': accessFor(t.projectId),
    'createdBy': _uid,
    'updatedBy': _uid,
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
    'completedAt': null,
  };
}
