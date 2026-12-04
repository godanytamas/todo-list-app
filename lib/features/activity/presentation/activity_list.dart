import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../sharing/presentation/member_label.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/task_kind.dart';
import '../application/activity_providers.dart';
import '../domain/activity_entry.dart';

/// A feladat tevékenységnaplója: ki, mikor, mit módosított, a
/// megjegyzésekkel azonos dobozokban, oldalanként 10 bejegyzés.
class TaskActivity extends ConsumerStatefulWidget {
  const TaskActivity({super.key, required this.task});

  final TodoTask task;

  @override
  ConsumerState<TaskActivity> createState() => _TaskActivityState();
}

class _TaskActivityState extends ConsumerState<TaskActivity> {
  static const _pageSize = 10;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(projectProvider(widget.task.projectId));
    if (project == null) return const SizedBox.shrink();
    return _entries(context, project);
  }

  Widget _entries(BuildContext context, Project project) {
    final theme = Theme.of(context);
    final entries =
        ref
            .watch(
              taskActivityProvider((
                projectId: widget.task.projectId,
                taskId: widget.task.id,
              )),
            )
            .value ??
        const <ActivityEntry>[];
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          context.l10n.activityEmpty,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    // Lapozás: oldalanként legfeljebb 10 bejegyzés.
    final pages = (entries.length + _pageSize - 1) ~/ _pageSize;
    final page = _page.clamp(0, pages - 1);
    final from = page * _pageSize;
    final to = (from + _pageSize).clamp(0, entries.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          key: const Key('taskActivity'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in entries.sublist(from, to))
              _ActivityTile(entry: e, project: project),
          ],
        ),
        if (pages > 1)
          Row(
            key: const Key('taskActivityPager'),
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${from + 1}–$to / ${entries.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: const Key('activityPrev'),
                tooltip: MaterialLocalizations.of(context).previousPageTooltip,
                onPressed: page == 0
                    ? null
                    : () => setState(() => _page = page - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                key: const Key('activityNext'),
                tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                onPressed: page >= pages - 1
                    ? null
                    : () => setState(() => _page = page + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }
}

class _ActivityTile extends ConsumerWidget {
  const _ActivityTile({required this.entry, required this.project});

  final ActivityEntry entry;
  final Project project;

  static IconData _icon(ActivityAction a) => switch (a) {
    ActivityAction.taskCreated => Icons.add_task,
    ActivityAction.taskUpdated => Icons.edit_outlined,
    ActivityAction.taskRenamed => Icons.drive_file_rename_outline,
    ActivityAction.taskCompleted => Icons.task_alt,
    ActivityAction.taskClosed => Icons.block,
    ActivityAction.taskReopened => Icons.replay,
    ActivityAction.taskDeleted => Icons.delete_outline,
    ActivityAction.taskAssigned => Icons.person_add_alt_outlined,
    ActivityAction.taskUnassigned => Icons.person_remove_outlined,
    ActivityAction.taskStateChanged => Icons.view_column_outlined,
    ActivityAction.taskCommented => Icons.chat_bubble_outline,
    ActivityAction.noteCreated => Icons.note_add_outlined,
    ActivityAction.noteRenamed => Icons.drive_file_rename_outline,
    ActivityAction.noteDeleted => Icons.delete_outline,
    ActivityAction.noteArchived => Icons.archive_outlined,
    ActivityAction.noteRestored => Icons.unarchive_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final me = ref.watch(currentUidProvider);
    final e = entry;
    final actor = memberLabel(l10n, project, e.actorId, me: me);
    final title = e.title.isEmpty ? '–' : e.title;
    final detail = e.detail ?? '';
    final state = project.states.where((s) => s.id == detail).firstOrNull;
    // A feladat adatlapján nem kell a cím: csak a művelet.
    final text = switch (e.action) {
      ActivityAction.taskCreated => l10n.activityDoCreated,
      ActivityAction.taskUpdated => l10n.activityDoUpdated,
      ActivityAction.taskRenamed => l10n.activityDoRenamed(detail, title),
      ActivityAction.taskCompleted => l10n.activityDoCompleted,
      ActivityAction.taskClosed => l10n.activityDoClosed,
      ActivityAction.taskReopened => l10n.activityDoReopened,
      ActivityAction.taskDeleted => l10n.activityDoDeleted,
      ActivityAction.taskAssigned => l10n.activityDoAssigned,
      ActivityAction.taskUnassigned => l10n.activityDoUnassigned,
      ActivityAction.taskStateChanged => l10n.activityDoStateChanged(
        state == null ? '–' : stateLabel(state, l10n),
      ),
      ActivityAction.taskCommented => l10n.activityDoCommented,
      ActivityAction.noteCreated => l10n.activityNoteCreated(actor, title),
      ActivityAction.noteRenamed => l10n.activityNoteRenamed(
        actor,
        detail,
        title,
      ),
      ActivityAction.noteDeleted => l10n.activityNoteDeleted(actor, title),
      ActivityAction.noteArchived => l10n.activityNoteArchived(actor, title),
      ActivityAction.noteRestored => l10n.activityNoteRestored(actor, title),
    };
    final isNote = e.noteId != null && e.taskId == null;
    // Kiemelt jelvény a szereplőnek (pl. „Te”) és a felelősnek.
    Widget badge(String label, String uid) => Container(
      key: Key('activityBadge-${e.id}-$uid'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final at = e.createdAt;
    final when = at == null
        ? ''
        : '${AppDates.friendly(at, l10n)} ${DateFormat.Hm().format(at)}';
    // Ugyanolyan doboz, mint egy megjegyzés.
    return Container(
      key: Key('activity-${e.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              _icon(e.action),
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (!isNote) badge(actor, e.actorId),
                    Text(text, style: theme.textTheme.bodyMedium),
                    if (e.action == ActivityAction.taskAssigned)
                      badge(memberLabel(l10n, project, detail, me: me), detail),
                  ],
                ),
                if (when.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    when,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
