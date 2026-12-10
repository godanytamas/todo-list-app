import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/settings/app_preferences.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../../../core/widgets/count_badge.dart';
import '../../../../core/widgets/page_width.dart';
import '../../../projects/application/projects_providers.dart';
import '../../../tasks/application/task_sorting.dart';
import '../../../tasks/application/tasks_providers.dart';
import '../../../tasks/domain/todo_task.dart';
import '../../../tasks/presentation/widgets/task_tile.dart';
import '../../../timetracking/presentation/duration_format.dart';
import '../../application/releases_providers.dart';
import '../../domain/release.dart';
import 'release_ui.dart';

/// A release nézetben elrejtjük-e a kiadott release-eket (eszközönként).
final hideReleasedProvider = NotifierProvider<HideReleased, bool>(
  HideReleased.new,
);

class HideReleased extends Notifier<bool> {
  static const _key = 'hideReleased';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(_key) ?? false;

  Future<void> set(bool v) async {
    state = v;
    await ref.read(sharedPreferencesProvider).setBool(_key, v);
  }
}

/// Release nézet: a projekt release-ei összecsukható szekciókban (név,
/// dátum, haladás, darabszám, alattuk a feladataik). A feladatok
/// áthúzhatók a release-ek között (telefonon hosszú nyomással); meglévő
/// feladatot a release adatlapján lehet hozzáadni.
class ReleaseBoard extends ConsumerWidget {
  const ReleaseBoard({
    super.key,
    required this.projectId,
    required this.tasks,
    this.header = const [],
  });

  final String projectId;
  final AsyncValue<List<TodoTask>> tasks;
  final List<Widget> header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final project = ref.watch(projectProvider(projectId));
    final releasesAsync = ref.watch(projectReleasesProvider(projectId));
    final hide = ref.watch(hideReleasedProvider);
    final locked = project?.locked ?? true;
    final projectColor = project?.colorValue ?? 0xFF003049;
    return AsyncValueView(
      value: tasks,
      data: (all) {
        final releases = releasesAsync.value ?? const <Release>[];
        final known = {for (final r in releases) r.id};
        final visible = [
          for (final r in releases)
            if (!(hide && r.isReleased)) r,
        ];
        final released = releases.where((r) => r.isReleased).length;
        final byRelease = <String, List<TodoTask>>{};
        for (final t in all) {
          final rid = t.releaseId;
          // A lezárt (nem releváns) feladat nem számít a release-be.
          if (rid != null && known.contains(rid) && !t.isClosed) {
            (byRelease[rid] ??= []).add(t);
          }
        }
        for (final l in byRelease.values) {
          l.sort(TaskSorting.compare);
        }
        final longPress = !Breakpoints.isWide(context);

        return PageGutterBuilder(
          builder: (context, gutter) => ListView(
            key: const Key('releaseBoard'),
            padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 96),
            children: [
              ...header,
              // Balra a szűrők, jobbra az „Új release” (mint a jegyzeteknél).
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (released > 0)
                          FilterChip(
                            key: const Key('hideReleasedToggle'),
                            label: Text(l10n.releaseHideReleased(released)),
                            labelStyle: TextStyle(
                              color: AppTheme.chipForeground(context, hide),
                            ),
                            showCheckmark: false,
                            avatar: Icon(
                              hide
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 16,
                              color: AppTheme.chipForeground(context, hide),
                            ),
                            selected: hide,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onSelected: (v) => unawaited(
                              ref.read(hideReleasedProvider.notifier).set(v),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!locked)
                    TextButton.icon(
                      key: const Key('releaseNew'),
                      onPressed: () => unawaited(
                        showNewReleaseSheet(context, projectId: projectId),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.releaseNew),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (releases.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    l10n.releaseEmpty,
                    key: const Key('releaseEmpty'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              for (final r in visible)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ReleaseSection(
                    key: Key('releaseSection-${r.id}'),
                    release: r,
                    color: Color(r.colorOr(projectColor)),
                    tasks: byRelease[r.id] ?? const [],
                    progress: ReleaseProgress.of(r.id, byRelease[r.id] ?? []),
                    longPress: longPress,
                    locked: locked,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A szekció kerete: áthúzáskor kiemelve.
class _DropFrame extends ConsumerWidget {
  const _DropFrame({
    required this.releaseId,
    required this.locked,
    required this.child,
  });

  /// Ide kerül a ráhúzott feladat.
  final String releaseId;
  final bool locked;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DragTarget<TodoTask>(
      onWillAcceptWithDetails: (d) => !locked && d.data.releaseId != releaseId,
      onAcceptWithDetails: (d) => unawaited(
        ref.read(tasksRepositoryProvider).setRelease(d.data, releaseId),
      ),
      builder: (context, candidates, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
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
        child: child,
      ),
    );
  }
}

class _ReleaseSection extends ConsumerWidget {
  const _ReleaseSection({
    super.key,
    required this.release,
    required this.color,
    required this.tasks,
    required this.progress,
    required this.longPress,
    required this.locked,
  });

  final Release release;
  final Color color;
  final List<TodoTask> tasks;
  final ReleaseProgress progress;
  final bool longPress;
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final collapsed = ref.watch(collapsedReleasesProvider).contains(release.id);
    final meta = TextStyle(
      fontSize: AppFontSizes.releaseMeta,
      color: scheme.onSurfaceVariant,
    );
    return _DropFrame(
      releaseId: release.id,
      locked: locked,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: Key('releaseCollapse-${release.id}'),
                visualDensity: VisualDensity.compact,
                tooltip: collapsed ? l10n.releaseExpand : l10n.releaseCollapse,
                icon: Icon(collapsed ? Icons.chevron_right : Icons.expand_more),
                onPressed: () => ref
                    .read(collapsedReleasesProvider.notifier)
                    .toggle(release.id),
              ),
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              // A név és az állapot balra, a darabszám a sor végén.
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: InkWell(
                        key: Key('releaseOpen-${release.id}'),
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => openRelease(context, release),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            release.name,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: AppFontSizes.releaseTitle,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ReleaseStatusChip(status: release.status),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CountBadge(count: tasks.length),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(48, 2, 4, 0),
            child: Wrap(
              spacing: 14,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ReleaseDateLabel(release: release),
                Text(
                  l10n.releaseProgress(
                    progress.done,
                    progress.total,
                    (progress.ratio * 100).round(),
                  ),
                  key: Key('releaseProgress-${release.id}'),
                  style: meta,
                ),
                if (progress.minutes > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      Text(formatMinutes(l10n, progress.minutes), style: meta),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(48, 8, 4, 4),
            child: ReleaseProgressBar(progress: progress, color: color),
          ),
          if (!collapsed) ...[
            const SizedBox(height: 8),
            if (tasks.isEmpty)
              _EmptyDrop(text: l10n.releaseDropHere)
            else
              for (final t in tasks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DraggableTask(
                    task: t,
                    longPress: longPress,
                    locked: locked,
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _EmptyDrop extends StatelessWidget {
  const _EmptyDrop({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _DraggableTask extends StatelessWidget {
  const _DraggableTask({
    required this.task,
    required this.longPress,
    required this.locked,
  });

  final TodoTask task;
  final bool longPress;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final tile = TaskTile(
      key: ValueKey('release-task-${task.id}'),
      task: task,
      showState: true,
    );
    if (locked) return tile;
    final feedback = LayoutBuilder(
      builder: (context, _) => Material(
        elevation: 6,
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: SizedBox(
          width: 360,
          child: TaskTile(task: task, showState: false),
        ),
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
