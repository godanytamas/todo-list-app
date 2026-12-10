import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/project_note.dart';
import '../../projects/domain/project.dart';
import '../../sharing/presentation/member_label.dart';
import '../../tasks/data/task_sync.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/task_kind.dart';

/// Egy ütköző mezőcsoport neve a felületen.
String syncGroupLabel(AppLocalizations l10n, String collection, String group) {
  if (collection == NotesRepository.syncCollection) {
    return group == NotesRepository.syncTitle
        ? l10n.syncGroupTitle
        : l10n.syncGroupNoteContent;
  }
  return switch (group) {
    TaskSync.title => l10n.syncGroupTitle,
    TaskSync.notes => l10n.syncGroupNotes,
    TaskSync.status => l10n.syncGroupStatus,
    TaskSync.urgent => l10n.syncGroupUrgent,
    TaskSync.type => l10n.syncGroupType,
    TaskSync.assignee => l10n.syncGroupAssignee,
    TaskSync.schedule => l10n.syncGroupSchedule,
    TaskSync.tags => l10n.syncGroupTags,
    TaskSync.subtasks => l10n.syncGroupSubtasks,
    TaskSync.attachments => l10n.syncGroupAttachments,
    TaskSync.release => l10n.syncGroupRelease,
    _ => group,
  };
}

/// Egy mezőcsoport értéke olvasható szövegként (a kanonikus értékből,
/// lásd `FieldSync.decode`).
String syncValueText(
  AppLocalizations l10n, {
  required String collection,
  required String group,
  required Object? value,
  Project? project,
  String? me,
  Map<String, String> releaseNames = const {},
}) {
  String text(Object? v) {
    final s = (v is String ? v : '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return l10n.syncValueEmpty;
    return s.length <= 200 ? s : '${s.substring(0, 200)}…';
  }

  if (collection == NotesRepository.syncCollection) {
    return group == NotesRepository.syncTitle
        ? text(value)
        : text(notePlainText(value as String?));
  }
  final m = value is Map ? value : const <String, Object?>{};
  switch (group) {
    case TaskSync.title:
      return text(value);
    case TaskSync.notes:
      return text(m['text']);
    case TaskSync.status:
      if (m['done'] == true) {
        return m['closed'] == true ? l10n.syncValueClosed : l10n.syncValueDone;
      }
      final state = m['state'];
      for (final s in project?.states ?? const []) {
        if (s.id == state) return stateLabel(s, l10n);
      }
      return l10n.syncValueOpen;
    case TaskSync.urgent:
      return value == true ? l10n.syncValueYes : l10n.syncValueNo;
    case TaskSync.type:
      return taskTypeLabel(TaskType.parse(value), l10n);
    case TaskSync.assignee:
      return value is String && value.isNotEmpty
          ? memberLabel(l10n, project, value, me: me)
          : l10n.syncValueNone;
    case TaskSync.schedule:
      final due = switch (m['due']) {
        final Timestamp t => t.toDate(),
        final DateTime d => d,
        _ => null,
      };
      if (due == null) return l10n.syncValueNone;
      final day = DateFormat.yMMMd().format(due);
      final at = m['time'] == true ? ' ${DateFormat.Hm().format(due)}' : '';
      final rec = m['rec'] != null ? ', ${l10n.syncValueRepeats}' : '';
      return '$day$at$rec';
    case TaskSync.tags:
      final tags = [
        if (value is List)
          for (final t in value) ?(t is String ? t : null),
      ];
      return tags.isEmpty ? l10n.syncValueNone : tags.join(', ');
    case TaskSync.subtasks:
      final list = [
        if (value is List)
          for (final s in value) ?(s is Map ? s : null),
      ];
      if (list.isEmpty) return l10n.syncValueNone;
      final done = list.where((s) => s['done'] == true).length;
      final titles = [for (final s in list) '${s['title'] ?? ''}'].join(', ');
      return '${l10n.syncValueSubtasks(done, list.length)}: ${text(titles)}';
    case TaskSync.attachments:
      final n = value is List ? value.length : 0;
      return n == 0 ? l10n.syncValueNone : l10n.syncValueAttachments(n);
    case TaskSync.release:
      return value is String && value.isNotEmpty
          ? releaseNames[value] ?? l10n.releaseUnknown
          : l10n.releaseBacklog;
  }
  return text(FieldSync.encode(value));
}
