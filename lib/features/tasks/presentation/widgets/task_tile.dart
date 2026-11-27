import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/date_utils.dart';
import '../../application/tasks_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/todo_task.dart';
import 'recurrence_picker.dart';
import 'task_editor_sheet.dart';

/// Egy feladat sora: pipa, cím, prioritás, határidő, címkék és a
/// részfeladatok alapján számolt készültség.
class TaskTile extends ConsumerWidget {
  const TaskTile({
    super.key,
    required this.task,
    this.contextLabel,
    this.onDoneChanged,
  });

  final TodoTask task;

  /// Értesítés a kész állapot változásáról (pl. hogy a kipipált feladat
  /// a képernyő elhagyásáig a helyén maradjon).
  final void Function(TodoTask task, bool done)? onDoneChanged;

  /// Opcionális kontextus (pl. "Projekt · Lista") a nyitólapon.
  final String? contextLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = task.subtaskProgress;
    final overdue = task.isOverdue(DateTime.now());
    final muted = scheme.onSurfaceVariant;
    final l10n = context.l10n;

    final meta = <Widget>[
      if (task.isUrgent)
        _Meta(
          icon: Icons.flag_rounded,
          text: l10n.taskUrgent,
          color: AppColors.urgent,
        ),
      if (task.dueDate != null)
        _Meta(
          icon: task.hasDueTime
              ? Icons.notifications_none_rounded
              : Icons.event_outlined,
          text: AppDates.friendly(
            task.dueDate!,
            l10n,
            withTime: task.hasDueTime,
          ),
          color: overdue ? scheme.error : muted,
        ),
      if (task.recurrence != null)
        _Meta(
          icon: Icons.repeat_rounded,
          text: RecurrenceText.describe(task.recurrence!, l10n),
          color: muted,
        ),
      if (progress != null)
        _Meta(
          icon: Icons.checklist_rounded,
          text:
              '${task.completedSubtasks}/${task.subtasks.length} · '
              '${(progress * 100).round()}%',
          color: muted,
        ),
      for (final tag in task.tags)
        _Meta(icon: Icons.sell_outlined, text: tag, color: scheme.primary),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showTaskEditor(
          context,
          projectId: task.projectId,
          listId: task.listId,
          initial: task,
          onDoneChanged: onDoneChanged,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 12, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: task.isDone,
                shape: const CircleBorder(),
                side: BorderSide(
                  color: task.isUrgent ? AppColors.urgent : scheme.outline,
                  width: 2,
                ),
                onChanged: (v) {
                  final done = v ?? false;
                  onDoneChanged?.call(task, done);
                  unawaited(
                    ref.read(tasksRepositoryProvider).setDone(task, done),
                  );
                },
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          decoration: task.isDone
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isDone ? muted : null,
                        ),
                      ),
                      if (contextLabel != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          contextLabel!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(spacing: 12, runSpacing: 4, children: meta),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 4),
      Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
      ),
    ],
  );
}
