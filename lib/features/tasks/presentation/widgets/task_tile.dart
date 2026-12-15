import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/providers/firebase_providers.dart';
import '../../../sharing/presentation/member_label.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/blob_decoration.dart';
import '../../../../core/widgets/swipe_to_delete.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/date_utils.dart';
import '../../application/attachments.dart';
import '../../application/tasks_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/todo_task.dart';
import '../../../projects/application/projects_providers.dart';
import '../../../projects/domain/project_state.dart';
import 'task_kind.dart';
import 'recurrence_picker.dart';
import 'task_editor_sheet.dart';
import '../../../../core/theme/app_font_sizes.dart';

/// Egy feladat sora: pipa, cím, prioritás, határidő, címkék és a
/// részfeladatok alapján számolt készültség.
class TaskTile extends ConsumerStatefulWidget {
  const TaskTile({
    super.key,
    required this.task,
    this.contextLabel,
    this.onDoneChanged,
    this.showUrgent = true,
    this.showCompletedAt = false,
    this.featuredColor,
    this.showState = false,
    this.trailing,
  });

  /// A kártya jobb szélén (pl. a release adatlapján a kivétel gombja).
  final Widget? trailing;

  /// A munkafolyamat-állapot (pl. „Folyamatban”) a soron: a projekt
  /// listanézetében, ha a projektnek saját állapotai vannak.
  final bool showState;

  final TodoTask task;

  /// A sürgős jelölés a soron (a sürgős szegmensben felesleges).
  final bool showUrgent;

  /// Kiemelt kártya: teli háttérszín díszítő folttal, fehér szöveggel
  /// (az összesítő legelső, legsürgősebb feladata).
  final Color? featuredColor;

  /// A lezárás ideje a soron (a lezárt feladatok listájában).
  final bool showCompletedAt;

  /// Értesítés a kész állapot változásáról (pl. hogy a kipipált feladat
  /// a képernyő elhagyásáig a helyén maradjon).
  final void Function(TodoTask task, bool done)? onDoneChanged;

  /// Opcionális kontextus (pl. "Projekt · Lista") a nyitólapon.
  final String? contextLabel;

  @override
  ConsumerState<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends ConsumerState<TaskTile> {
  bool _expanded = false;

  TodoTask get task => widget.task;
  bool get showUrgent => widget.showUrgent;
  String? get contextLabel => widget.contextLabel;
  void Function(TodoTask task, bool done)? get onDoneChanged =>
      widget.onDoneChanged;

  void _deleteWithUndo(BuildContext context) {
    final repo = ref.read(tasksRepositoryProvider);
    final deleted = task;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final files = ref.read(attachmentActionsProvider);
    unawaited(repo.delete(deleted.id, task: deleted));
    messenger.hideCurrentSnackBar();
    final bar = messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10),
        persist: false,
        content: Text(l10n.taskDeletedSnack),
        action: SnackBarAction(
          label: l10n.commonUndo,
          onPressed: () => unawaited(repo.save(deleted, isNew: true)),
        ),
      ),
    );
    // A csatolt fájlok csak akkor törlődnek, ha nem vonták vissza.
    unawaited(
      bar.closed.then((reason) {
        if (reason != SnackBarClosedReason.action) {
          files.deleteAll(deleted.attachments);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final featured = widget.featuredColor;
    final baseTheme = Theme.of(context);
    // Kiemelt kártyán minden szín a teli háttérhez igazodik.
    final theme = featured == null
        ? baseTheme
        : baseTheme.copyWith(
            colorScheme: baseTheme.colorScheme.copyWith(
              onSurface: onColor(featured),
              onSurfaceVariant: onColor(featured).withValues(alpha: 0.8),
              primary: onColor(featured),
              error: AppColors.sun,
              outline: onColor(featured),
            ),
            iconTheme: IconThemeData(color: onColor(featured)),
          );
    final scheme = theme.colorScheme;
    final progress = task.subtaskProgress;
    final overdue = task.isOverdue(DateTime.now());
    final muted = scheme.onSurfaceVariant;
    final l10n = context.l10n;

    final completedAt = task.completedAt ?? DateTime.now();
    final project = task.projectId.isEmpty
        ? null
        : ref.watch(projectProvider(task.projectId));
    final states = project?.states;
    final assignee = task.assigneeId;
    final stateId = states == null
        ? null
        : ProjectStates.effectiveId(task, states);
    // A nyitott feladat állapota (a kész a pipából látszik); csak ha a
    // projektnek a teendő/kész mellett saját állapotai is vannak.
    final midState =
        widget.showState && states != null && states.length > 2 && !task.isDone
        ? states.firstWhere((s) => s.id == stateId)
        : null;
    final meta = <Widget>[
      if (task.type != TaskType.task)
        _Code(
          text: taskTypeLabel(task.type, l10n).toUpperCase(),
          color: task.type == TaskType.bug
              ? AppColors.taskTypeBug
              : AppColors.taskTypeQuestion,
        ),
      if (midState != null)
        _StateMeta(
          text: stateLabel(midState, l10n),
          first: states!.first.id == midState.id,
        ),
      // A felelős (megosztott projektben).
      if (assignee != null && project != null)
        _Meta(
          key: Key('assigneeMeta-${task.id}'),
          icon: Icons.person_outline,
          text: memberLabel(
            l10n,
            project,
            assignee,
            me: ref.watch(currentUidProvider),
          ),
          color: featured == null ? scheme.primary : muted,
        ),
      // Lezárva elkészülés nélkül.
      if (task.isClosed)
        _Meta(
          key: Key('closedMeta-${task.id}'),
          icon: Icons.block,
          text: l10n.taskClosed,
          color: muted,
        ),
      if (widget.showCompletedAt && task.isCompleted)
        _Meta(
          icon: Icons.task_alt,
          text: l10n.taskCompletedAt(
            AppDates.friendly(completedAt, l10n, withTime: true),
          ),
          color: muted,
        ),
      if (task.isUrgent && showUrgent)
        _Meta(
          icon: Icons.flag_rounded,
          text: l10n.taskUrgent,
          color: featured == null ? AppColors.urgent : AppColors.sun,
          mono: false,
        ),
      if (task.dueDate != null)
        _Meta(
          icon: task.reminder != null
              ? Icons.notifications_active_outlined
              : (task.hasDueTime ? Icons.schedule : Icons.event_outlined),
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
      if (task.attachments.isNotEmpty)
        _Meta(
          key: Key('attachmentsMeta-${task.id}'),
          icon: Icons.attach_file_rounded,
          text: '${task.attachments.length}',
          color: muted,
        ),
      // A címkék egy elemként, vesszővel elválasztva, szürkén (mint a
      // dátum).
      if (task.tags.isNotEmpty)
        for (final tag in task.tags)
          _TagChip(key: Key('taskTileTag-$tag'), text: tag),
    ];

    final card = Card(
      color: featured == null ? null : Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // A színes kiemelt kártyán marad az alap hover.
        hoverColor: featured == null ? AppTheme.cardHover(context) : null,
        onTap: () => openTask(context, task),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 10, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: task.isDone,
                side: BorderSide(
                  color: task.isUrgent && featured == null
                      ? AppColors.urgent
                      : scheme.outline,
                  width: 1.5,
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
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: AppFontSizes.taskTileTitle,
                          decoration: task.isDone
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isDone
                              ? muted
                              : (featured == null ? null : scheme.onSurface),
                        ),
                      ),
                      if (contextLabel != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          contextLabel!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: AppFontSizes.taskTileContext,
                            color: muted,
                          ),
                        ),
                      ],
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: meta,
                        ),
                      ],
                      // Kinyitva a részfeladatok is kipipálhatók a listában.
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _expanded && task.subtasks.isNotEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  key: const Key('subtaskList'),
                                  children: [
                                    for (final s in task.subtasks)
                                      _SubtaskRow(
                                        key: ValueKey('sub-${s.id}'),
                                        title: s.title,
                                        done: s.isDone,
                                        onChanged: (v) => unawaited(
                                          ref
                                              .read(tasksRepositoryProvider)
                                              .setSubtaskDone(task, s.id, v),
                                        ),
                                      ),
                                  ],
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ),
              if (task.subtasks.isNotEmpty)
                IconButton(
                  key: Key('expand-${task.id}'),
                  tooltip: _expanded ? l10n.commonCollapse : l10n.commonExpand,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more),
                  ),
                ),
              ?widget.trailing,
            ],
          ),
        ),
      ),
    );
    if (featured == null) {
      // Telefonon balra húzva törölhető, visszavonással.
      return SwipeToDelete(
        itemKey: task.id,
        onDelete: () => _deleteWithUndo(context),
        actions: [
          // Archiválás = lezárás (a lezárt feladatnál visszanyitás).
          SwipeAction(
            key: Key('swipeArchive-${task.id}'),
            icon: task.isDone ? Icons.undo_rounded : Icons.archive_outlined,
            label: task.isDone ? l10n.taskReopen : l10n.taskArchive,
            color: AppColors.brand,
            onTap: () {
              onDoneChanged?.call(task, !task.isDone);
              unawaited(
                ref.read(tasksRepositoryProvider).setDone(task, !task.isDone),
              );
            },
          ),
        ],
        child: card,
      );
    }
    return Theme(
      data: theme,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              child: ColoredBox(color: featured),
            ),
          ),
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              child: Stack(
                children: [
                  BlobDecoration(
                    color: Colors.black.withValues(alpha: 0.14),
                    secondary: Colors.white.withValues(alpha: 0.22),
                    seed: 5,
                    scale: 1.6,
                  ),
                ],
              ),
            ),
          ),
          card,
        ],
      ),
    );
  }
}

class _SubtaskRow extends StatelessWidget {
  const _SubtaskRow({
    super.key,
    required this.title,
    required this.done,
    required this.onChanged,
  });

  final String title;
  final bool done;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        SizedBox.square(
          dimension: 32,
          child: Checkbox(
            value: done,
            visualDensity: VisualDensity.compact,
            onChanged: (v) => onChanged(v ?? false),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: AppFontSizes.taskTileSubtask,
              decoration: done ? TextDecoration.lineThrough : null,
              color: done ? muted : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    super.key,
    required this.icon,
    required this.text,
    required this.color,
    this.mono = true,
  });

  final IconData icon;
  final String text;
  final Color color;
  final bool mono;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 4),
      Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: mono
              ? AppFontSizes.taskTileMetaMono
              : AppFontSizes.taskTileMeta,
          fontFamily: mono ? AppTheme.monoFamily : null,
          color: color,
        ),
      ),
    ],
  );
}

/// Típuskód (HIBA, KÉRDÉS) nagybetűvel, monospace betűvel.
class _Code extends StatelessWidget {
  const _Code({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: AppTheme.monoFamily,
      fontSize: AppFontSizes.taskTypeCode,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.3,
      color: color,
    ),
  );
}

/// Állapot: színes pötty + név.
class _StateMeta extends StatelessWidget {
  const _StateMeta({required this.text, required this.first});
  final String text;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: first ? scheme.outline : AppColors.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: AppFontSizes.taskTileState,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}

/// Címke kis szürke lapkán.
class _TagChip extends StatelessWidget {
  const _TagChip({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: AppFontSizes.taskTileTag,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
