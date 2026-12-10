import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/recurrence.dart';
import '../domain/reminder.dart';
import '../domain/subtask.dart';
import '../domain/task_attachment.dart';
import '../domain/todo_task.dart';

/// A feladat mezőcsoportjai az ütközésfelismeréshez (lásd `FieldSync`).
///
/// Egy csoport az, amit a felhasználó egyben szerkeszt (pl. a határidő a
/// hozzá tartozó időponttal, ismétlődéssel és emlékeztetővel). Az ütközés
/// csoport szinten derül ki: ha két ember ugyanazt a csoportot módosította
/// egymás változását nem látva. Különböző csoportok módosításai nem
/// ütköznek, mert a mentés csak a megváltozott csoportokat írja.
abstract final class TaskSync {
  static const collection = 'tasks';

  static const title = 'title';
  static const notes = 'notes';
  static const status = 'status';
  static const urgent = 'urgent';
  static const type = 'type';
  static const assignee = 'assignee';
  static const schedule = 'schedule';
  static const tags = 'tags';
  static const subtasks = 'subtasks';
  static const attachments = 'attachments';
  static const release = 'release';

  /// Melyik csoporthoz mely Firestore mezők tartoznak (a mentés csak a
  /// megváltozott csoportok mezőit írja).
  static const fieldsOf = <String, List<String>>{
    title: ['title'],
    notes: ['notes', 'notesDelta'],
    status: ['isDone', 'closed', 'stateId', 'remindAt', 'reminderSent'],
    urgent: ['isUrgent'],
    type: ['type'],
    assignee: ['assigneeId'],
    schedule: [
      'dueDate',
      'hasDueTime',
      'recurrence',
      'reminder',
      'remindAt',
      'reminderSent',
    ],
    tags: ['tags'],
    subtasks: ['subtasks', 'subtaskDoneAt'],
    attachments: ['attachments'],
    release: ['releaseId'],
  };

  /// A feladat csoportjainak összehasonlítható értékei.
  static Map<String, Object?> groups(TodoTask t) => {
    title: t.title,
    notes: {'text': t.notes, 'delta': t.notesDelta},
    status: {
      'done': t.isDone,
      'closed': t.isDone && t.isClosed,
      'state': t.stateId,
    },
    urgent: t.isUrgent,
    type: t.type.name,
    assignee: t.projectId.isEmpty ? null : t.assigneeId,
    schedule: {
      'due': t.dueDate,
      'time': t.dueDate != null && t.hasDueTime,
      'rec': t.recurrence?.toMap(),
      'rem': t.dueDate == null ? null : t.reminder?.toMap(),
    },
    tags: t.tags,
    subtasks: [
      for (final s in t.subtasks)
        {'id': s.id, 'title': s.title, 'done': s.isDone},
    ],
    attachments: [for (final a in t.attachments) a.toMap()],
    release: t.projectId.isEmpty ? null : t.releaseId,
  };

  /// A [t] feladat, a [group] csoport [value] értékével (egy korábbi
  /// változat visszaállításához). Az értéket a `FieldSync.decode` adja.
  static TodoTask apply(TodoTask t, String group, Object? value) {
    final m = value is Map ? value : const <String, Object?>{};
    switch (group) {
      case title:
        return t.copyWith(title: value as String? ?? '');
      case notes:
        return t.copyWith(
          notes: m['text'] as String? ?? '',
          notesDelta: () => m['delta'] as String?,
        );
      case status:
        return t.copyWith(
          isDone: m['done'] as bool? ?? false,
          isClosed: m['closed'] as bool? ?? false,
          stateId: () => m['state'] as String?,
        );
      case urgent:
        return t.copyWith(isUrgent: value as bool? ?? false);
      case type:
        return t.copyWith(type: TaskType.parse(value));
      case assignee:
        return t.copyWith(assigneeId: () => value as String?);
      case schedule:
        return t.copyWith(
          dueDate: () => _date(m['due']),
          hasDueTime: m['time'] as bool? ?? false,
          recurrence: () => Recurrence.fromMap(m['rec']),
          reminder: () => Reminder.fromMap(m['rem']),
        );
      case tags:
        return t.copyWith(
          tags: [
            if (value is List)
              for (final v in value) ?(v is String ? v : null),
          ],
        );
      case subtasks:
        final old = {for (final s in t.subtasks) s.id: s};
        return t.copyWith(
          subtasks: [
            if (value is List)
              for (final v in value)
                if (v is Map)
                  Subtask(
                    id: v['id'] as String? ?? '',
                    title: v['title'] as String? ?? '',
                    isDone: v['done'] as bool? ?? false,
                    completedAt: (v['done'] as bool? ?? false)
                        ? old[v['id']]?.completedAt ?? DateTime.now()
                        : null,
                  ),
          ],
        );
      case attachments:
        return t.copyWith(attachments: TaskAttachment.listFrom(value));
      case release:
        return t.copyWith(releaseId: () => value as String?);
    }
    return t;
  }

  static DateTime? _date(Object? v) => switch (v) {
    Timestamp() => v.toDate(),
    DateTime() => v,
    _ => null,
  };
}
