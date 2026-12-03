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
    final text = switch (e.action) {
      ActivityAction.taskCreated => l10n.activityTaskCreated(actor, title),
      ActivityAction.taskUpdated => l10n.activityTaskUpdated(actor, title),
      ActivityAction.taskRenamed => l10n.activityTaskRenamed(
        actor,
        detail,
        title,
      ),
      ActivityAction.taskCompleted => l10n.activityTaskCompleted(actor, title),
      ActivityAction.taskClosed => l10n.activityTaskClosed(actor, title),
      ActivityAction.taskReopened => l10n.activityTaskReopened(actor, title),
      ActivityAction.taskDeleted => l10n.activityTaskDeleted(actor, title),
      ActivityAction.taskAssigned => l10n.activityTaskAssigned(
        actor,
        title,
        memberLabel(l10n, project, detail, me: me),
      ),
      ActivityAction.taskUnassigned => l10n.activityTaskUnassigned(
        actor,
        title,
      ),
      ActivityAction.taskStateChanged => l10n.activityTaskStateChanged(
        actor,
        title,
        state == null ? '–' : stateLabel(state, l10n),
      ),
      ActivityAction.taskCommented => l10n.activityTaskCommented(actor, title),
      ActivityAction.noteCreated => l10n.activityNoteCreated(actor, title),
      ActivityAction.noteRenamed => l10n.activityNoteRenamed(
        actor,
        detail,
        title,
      ),
      ActivityAction.noteDeleted => l10n.activityNoteDeleted(actor, title),
    };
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
                Text(text, style: theme.textTheme.bodyMedium),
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
