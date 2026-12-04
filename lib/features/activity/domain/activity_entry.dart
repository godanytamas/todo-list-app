/// Egy bejegyzés a projekt tevékenységnaplójában
/// (`projects/{projectId}/activity/{id}`).
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.actorId,
    required this.action,
    this.taskId,
    this.noteId,
    this.title = '',
    this.detail,
    this.createdAt,
  });

  final String id;

  /// Ki végezte a műveletet.
  final String actorId;
  final ActivityAction action;
  final String? taskId;
  final String? noteId;

  /// A feladat / jegyzet címe a művelet idején.
  final String title;

  /// Kiegészítő adat: hozzárendelésnél a felelős azonosítója, állapot
  /// váltásnál az állapot azonosítója, átnevezésnél a régi cím.
  final String? detail;
  final DateTime? createdAt;
}

enum ActivityAction {
  taskCreated,
  taskUpdated,
  taskRenamed,
  taskCompleted,
  taskClosed,
  taskReopened,
  taskDeleted,
  taskAssigned,
  taskUnassigned,
  taskStateChanged,
  taskCommented,
  noteCreated,
  noteRenamed,
  noteDeleted,
  noteArchived,
  noteRestored;

  static ActivityAction parse(Object? v) => ActivityAction.values.firstWhere(
    (a) => a.name == v,
    orElse: () => ActivityAction.taskUpdated,
  );
}
