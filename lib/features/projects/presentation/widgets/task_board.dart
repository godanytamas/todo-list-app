import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/settings/app_preferences.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../../../core/widgets/count_badge.dart';
import '../../../tasks/application/task_sorting.dart';
import '../../../tasks/application/tasks_providers.dart';
import '../../../tasks/domain/todo_task.dart';
import '../../../tasks/presentation/widgets/task_kind.dart';
import '../../../tasks/presentation/widgets/task_tile.dart';
import '../../domain/project_state.dart';

/// A board nézetben megjelenített projektek (eszközönként megjegyezve).
final boardViewProvider = NotifierProvider<BoardView, Set<String>>(
  BoardView.new,
);

class BoardView extends Notifier<Set<String>> {
  static const _key = 'boardProjects';

  @override
  Set<String> build() =>
      (ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [])
          .toSet();

  Future<void> set(String projectId, bool board) async {
    state = board ? {...state, projectId} : ({...state}..remove(projectId));
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_key, state.toList()..sort());
  }
}

/// Lista / board váltó a feladatok fejlécében.
class ViewToggle extends ConsumerWidget {
  const ViewToggle({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final board = ref.watch(boardViewProvider).contains(projectId);
    return SegmentedButton<bool>(
      key: const Key('viewToggle'),
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      segments: [
        ButtonSegment(
          value: false,
          icon: const Icon(Icons.view_agenda_outlined, size: 18),
          tooltip: l10n.viewList,
          label: Breakpoints.isWide(context) ? Text(l10n.viewList) : null,
        ),
        ButtonSegment(
          value: true,
          icon: const Icon(Icons.view_column_outlined, size: 18),
          tooltip: l10n.viewBoard,
          label: Breakpoints.isWide(context) ? Text(l10n.viewBoard) : null,
        ),
      ],
      selected: {board},
      onSelectionChanged: (v) => unawaited(
        ref.read(boardViewProvider.notifier).set(projectId, v.first),
      ),
    );
  }
}

/// Board nézet: oszloponként a projekt állapotai, bennük a feladatok.
/// Egy feladatot másik oszlopba húzva az állapota megváltozik (a kész
/// oszlopba húzva kipipálódik). Telefonon hosszú nyomással húzható.
class TaskBoard extends ConsumerWidget {
  const TaskBoard({
    super.key,
    required this.tasks,
    required this.states,
    required this.projectId,
    this.header = const [],
  });

  final AsyncValue<List<TodoTask>> tasks;
  final List<ProjectState> states;
  final String projectId;
  final List<Widget> header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = Breakpoints.isWide(context);
    final columnWidth = wide
        ? 300.0
        : (MediaQuery.sizeOf(context).width * 0.82).clamp(240.0, 340.0);
    return AsyncValueView(
      value: tasks,
      data: (all) {
        final byState = {for (final s in states) s.id: <TodoTask>[]};
        for (final t in all) {
          // A lezárt (nem releváns) feladat nem látszik a táblán.
          if (t.isClosed) continue;
          byState[ProjectStates.effectiveId(t, states)]!.add(t);
        }
        for (final list in byState.values) {
          list.sort(TaskSorting.compareIgnoringDone);
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            ...header,
            const SizedBox(height: 4),
            SingleChildScrollView(
              key: const Key('taskBoard'),
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  for (final s in states)
                    _BoardColumn(
                      state: s,
                      isDone: s.id == states.last.id,
                      tasks: byState[s.id]!,
                      width: columnWidth,
                      longPress: !wide,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BoardColumn extends ConsumerWidget {
  const _BoardColumn({
    required this.state,
    required this.isDone,
    required this.tasks,
    required this.width,
    required this.longPress,
  });

  final ProjectState state;
  final bool isDone;
  final List<TodoTask> tasks;
  final double width;
  final bool longPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return DragTarget<TodoTask>(
      key: Key('boardColumn-${state.id}'),
      onWillAcceptWithDetails: (d) => !tasks.any((t) => t.id == d.data.id),
      onAcceptWithDetails: (d) => unawaited(
        ref
            .read(tasksRepositoryProvider)
            .moveToState(d.data, state.id, isDoneState: isDone),
      ),
      builder: (context, candidates, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: width,
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          // Ugyanaz a háttér, mint a kitöltött mezőké.
          // Sötét témában halványabb, mint a mezők.
          color: candidates.isNotEmpty
              ? scheme.primary.withValues(alpha: 0.10)
              : theme.brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.02)
              : theme.inputDecorationTheme.fillColor ?? scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(
            color: candidates.isEmpty ? Colors.transparent : scheme.primary,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 0, 4, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      stateLabel(state, l10n),
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  CountBadge(count: tasks.length),
                ],
              ),
            ),
            if (tasks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l10n.boardEmptyColumn,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final t in tasks)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DraggableTask(
                  task: t,
                  width: width - 16,
                  longPress: longPress,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DraggableTask extends StatelessWidget {
  const _DraggableTask({
    required this.task,
    required this.width,
    required this.longPress,
  });

  final TodoTask task;
  final double width;
  final bool longPress;

  @override
  Widget build(BuildContext context) {
    final tile = TaskTile(
      key: ValueKey('board-${task.id}'),
      task: task,
      showState: false,
    );
    final feedback = Material(
      elevation: 6,
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: SizedBox(
        width: width,
        child: TaskTile(task: task, showState: false),
      ),
    );
    final placeholder = Opacity(opacity: 0.35, child: tile);
    return longPress
        ? LongPressDraggable<TodoTask>(
            data: task,
            feedback: feedback,
            childWhenDragging: placeholder,
            child: tile,
          )
        : Draggable<TodoTask>(
            data: task,
            feedback: feedback,
            childWhenDragging: placeholder,
            child: tile,
          );
  }
}
