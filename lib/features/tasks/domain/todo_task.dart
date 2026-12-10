import 'recurrence.dart';
import 'reminder.dart';
import 'subtask.dart';
import 'task_attachment.dart';
import '../../timetracking/domain/time_entry.dart';

/// A feladat típusa.
enum TaskType {
  task,
  bug,
  question;

  static TaskType parse(Object? v) =>
      values.where((t) => t.name == v).firstOrNull ?? task;
}

/// Feladat vagy emlékeztető.
///
/// Helye: egy projekt (`projectId`), vagy projekt nélkül a gyors lista
/// (`projectId` üres).
class TodoTask {
  const TodoTask({
    required this.id,
    required this.projectId,
    required this.title,
    this.notes = '',
    this.notesDelta,
    this.isDone = false,
    this.isClosed = false,
    this.isUrgent = false,
    this.recurrence,
    this.reminder,
    this.nextId,
    this.dueDate,
    this.hasDueTime = false,
    this.tags = const [],
    this.subtasks = const [],
    this.createdAt,
    this.completedAt,
    this.updatedAt,
    this.type = TaskType.task,
    this.stateId,
    this.attachments = const [],
    this.completedBy,
    this.assigneeId,
    this.updatedBy,
    this.timeEntries = const [],
    this.releaseId,
  });

  /// A projekt release-e, amelybe a feladat tartozik (egyszerre legfeljebb
  /// egy), vagy null: a „Backlog” (gyors listán mindig null).
  final String? releaseId;

  /// Típus: feladat, hiba vagy kérdés.
  final TaskType type;

  /// A projekt állapotai közül a feladaté (pl. „folyamatban”). Null vagy
  /// ismeretlen érték esetén a kész jelzés dönt: kész → utolsó, különben
  /// az első állapot.
  final String? stateId;

  /// Csatolt fájlok.
  final List<TaskAttachment> attachments;

  /// Ki pipálta ki (megosztott projektben a napi célhoz).
  final String? completedBy;

  /// Kire van bízva (megosztott projektben egy tag azonosítója).
  final String? assigneeId;

  /// Ki módosította utoljára (a szerver ez alapján értesít).
  final String? updatedBy;

  /// Ráfordított idő bejegyzései (külön, atomikusan íródnak; a feladat
  /// mentése nem írja őket felül).
  final List<TimeEntry> timeEntries;

  /// Összes ráfordított idő percben.
  int get totalMinutes => timeEntries.fold(0, (s, e) => s + e.minutes);

  final String id;
  final String projectId;
  final String title;

  /// A jegyzet egyszerű szövegként (kereséshez, előnézethez).
  final String notes;

  /// A formázott jegyzet (Quill Delta JSON), ha van.
  final String? notesDelta;

  /// Projekt nélküli (gyors listás) feladat.
  bool get isQuick => projectId.isEmpty;
  final bool isDone;

  /// Lezárva elkészülés nélkül (már nem releváns). Csak kész feladaton
  /// igaz; a napi célba nem számít bele.
  final bool isClosed;

  /// Ténylegesen elkészült (nem csak lezárták).
  bool get isCompleted => isDone && !isClosed;

  /// Sürgős feladat (külön szegmens az összesítőn).
  final bool isUrgent;

  /// Ütemezett feladat ismétlődési szabálya, vagy null.
  final Recurrence? recurrence;

  /// Ismétlődő feladat teljesítésekor létrehozott következő előfordulás
  /// azonosítója (a pipa visszavonásakor ezt töröljük).
  final String? nextId;

  bool get isRecurring => recurrence != null;

  /// Értesítés a határidő előtt (csak határidővel együtt érvényes).
  final Reminder? reminder;

  /// Mikor kell értesíteni, vagy null (nincs emlékeztető, nincs határidő,
  /// vagy már elvégezve).
  DateTime? get remindAt {
    final due = dueDate;
    final r = reminder;
    if (isDone || due == null || r == null) return null;
    return r.remindAt(due, hasTime: hasDueTime);
  }

  /// Határidő / emlékeztető időpontja.
  final DateTime? dueDate;

  /// Igaz, ha a [dueDate] konkrét időpontot is jelent (emlékeztető).
  final bool hasDueTime;
  final List<String> tags;
  final List<Subtask> subtasks;
  final DateTime? createdAt;
  final DateTime? completedAt;

  /// Utolsó módosítás (a projektek „utoljára frissítve” adatához).
  final DateTime? updatedAt;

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
    String? title,
    String? notes,
    String? Function()? notesDelta,
    bool? isDone,
    bool? isClosed,
    bool? isUrgent,
    Recurrence? Function()? recurrence,
    Reminder? Function()? reminder,
    String? Function()? nextId,
    DateTime? Function()? dueDate,
    bool? hasDueTime,
    List<String>? tags,
    List<Subtask>? subtasks,
    DateTime? Function()? completedAt,
    TaskType? type,
    String? Function()? stateId,
    List<TaskAttachment>? attachments,
    String? Function()? assigneeId,
    String? Function()? releaseId,
  }) => TodoTask(
    id: id,
    projectId: projectId ?? this.projectId,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    notesDelta: notesDelta != null ? notesDelta() : this.notesDelta,
    isDone: isDone ?? this.isDone,
    isClosed: (isDone ?? this.isDone) && (isClosed ?? this.isClosed),
    isUrgent: isUrgent ?? this.isUrgent,
    recurrence: recurrence != null ? recurrence() : this.recurrence,
    reminder: reminder != null ? reminder() : this.reminder,
    nextId: nextId != null ? nextId() : this.nextId,
    dueDate: dueDate != null ? dueDate() : this.dueDate,
    hasDueTime: hasDueTime ?? this.hasDueTime,
    tags: tags ?? this.tags,
    subtasks: subtasks ?? this.subtasks,
    createdAt: createdAt,
    updatedAt: updatedAt,
    completedAt: completedAt != null ? completedAt() : this.completedAt,
    type: type ?? this.type,
    stateId: stateId != null ? stateId() : this.stateId,
    attachments: attachments ?? this.attachments,
    completedBy: completedBy,
    assigneeId: assigneeId != null ? assigneeId() : this.assigneeId,
    updatedBy: updatedBy,
    timeEntries: timeEntries,
    releaseId: releaseId != null ? releaseId() : this.releaseId,
  );
}
