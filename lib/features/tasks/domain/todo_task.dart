import 'priority.dart';
import 'subtask.dart';

/// Feladat vagy emlékeztető egy listában.
class TodoTask {
  const TodoTask({
    required this.id,
    required this.projectId,
    required this.listId,
    required this.title,
    this.notes = '',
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
  final String notes;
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
    return DateTime(due.year, due.month, due.day)
        .isBefore(DateTime(now.year, now.month, now.day));
  }

  TodoTask copyWith({
    String? title,
    String? notes,
    bool? isDone,
    Priority? priority,
    DateTime? Function()? dueDate,
    bool? hasDueTime,
    List<String>? tags,
    List<Subtask>? subtasks,
    DateTime? Function()? completedAt,
  }) =>
      TodoTask(
        id: id,
        projectId: projectId,
        listId: listId,
        title: title ?? this.title,
        notes: notes ?? this.notes,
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
