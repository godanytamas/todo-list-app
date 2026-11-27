import 'priority.dart';
import 'subtask.dart';

/// Feladat vagy emlékeztető.
///
/// Helye: egy projekt mappája (`projectId` + `listId`), közvetlenül egy
/// projekt (`listId` üres), vagy projekt nélkül a gyors listán (mindkettő
/// üres).
class TodoTask {
  const TodoTask({
    required this.id,
    required this.projectId,
    required this.listId,
    required this.title,
    this.notes = '',
    this.notesDelta,
    this.isDone = false,
    this.priority = Priority.none,
    this.dueDate,
    this.hasDueTime = false,
    this.tags = const [],
    this.subtasks = const [],
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String projectId;
  final String listId;
  final String title;

  /// A jegyzet egyszerű szövegként (kereséshez, előnézethez).
  final String notes;

  /// A formázott jegyzet (Quill Delta JSON), ha van.
  final String? notesDelta;

  /// Projekt nélküli (gyors listás) feladat.
  bool get isQuick => projectId.isEmpty;
  final bool isDone;
  final Priority priority;

  /// Határidő / emlékeztető időpontja.
  final DateTime? dueDate;

  /// Igaz, ha a [dueDate] konkrét időpontot is jelent (emlékeztető).
  final bool hasDueTime;
  final List<String> tags;
  final List<Subtask> subtasks;
  final DateTime? createdAt;
  final DateTime? completedAt;

  int get completedSubtasks => subtasks.where((s) => s.isDone).length;

  /// A részfeladatok alapján számolt készültség (0.0–1.0), vagy null, ha
  /// nincs részfeladat.
  double? get subtaskProgress =>
      subtasks.isEmpty ? null : completedSubtasks / subtasks.length;

  /// Lejárt-e (nem elvégzett és a határidő elmúlt).
  bool isOverdue(DateTime now) {
    final due = dueDate;
    if (isDone || due == null) return false;
    if (hasDueTime) return due.isBefore(now);
    return DateTime(
      due.year,
      due.month,
      due.day,
    ).isBefore(DateTime(now.year, now.month, now.day));
  }

  TodoTask copyWith({
    String? projectId,
    String? listId,
    String? title,
    String? notes,
    String? Function()? notesDelta,
    bool? isDone,
    Priority? priority,
    DateTime? Function()? dueDate,
    bool? hasDueTime,
    List<String>? tags,
    List<Subtask>? subtasks,
    DateTime? Function()? completedAt,
  }) => TodoTask(
    id: id,
    projectId: projectId ?? this.projectId,
    listId: listId ?? this.listId,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    notesDelta: notesDelta != null ? notesDelta() : this.notesDelta,
    isDone: isDone ?? this.isDone,
    priority: priority ?? this.priority,
    dueDate: dueDate != null ? dueDate() : this.dueDate,
    hasDueTime: hasDueTime ?? this.hasDueTime,
    tags: tags ?? this.tags,
    subtasks: subtasks ?? this.subtasks,
    createdAt: createdAt,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
  );
}
