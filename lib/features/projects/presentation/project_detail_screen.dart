import '../../../core/widgets/async_value_view.dart';
import '../../search/presentation/recently_done_screen.dart';
import '../../tasks/domain/todo_task.dart';
import 'widgets/project_notes_view.dart';
import 'widgets/project_summary_view.dart';

import '../../subscription/domain/tier.dart';
import '../../subscription/presentation/pro_gate.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_200.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/presentation/widgets/task_list_view.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import 'widgets/project_archive.dart';
import 'widgets/project_breadcrumb.dart';
import 'widgets/project_view.dart';
import 'widgets/task_board.dart';
import '../../releases/application/releases_providers.dart';
import '../../releases/domain/release.dart';
import '../../releases/presentation/widgets/release_board.dart';
import '../../releases/presentation/widgets/roadmap_view.dart';
import '../../../core/theme/app_font_sizes.dart';

/// Projektenként: csak a rám bízott feladatok látszanak (munkamenetre).
final assignedToMeProvider = NotifierProvider<AssignedToMe, Set<String>>(
  AssignedToMe.new,
);

class AssignedToMe extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void set(String projectId, bool on) =>
      state = on ? {...state, projectId} : ({...state}..remove(projectId));
}

/// Projektenként: a feladatok oldalán a „Nemrég lezárt” fül van kiválasztva
/// (munkamenetre).
final projectDoneTabProvider = NotifierProvider<ProjectDoneTab, Set<String>>(
  ProjectDoneTab.new,
);

class ProjectDoneTab extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void set(String projectId, bool on) =>
      state = on ? {...state, projectId} : ({...state}..remove(projectId));
}

/// Egy projekt oldala. Az oldalmenü projekt menüje választja ki, melyik
/// rész látszik ([section]): összefoglaló, jegyzetek, feladatok, board,
/// release-ek vagy roadmap.
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({
    super.key,
    required this.projectId,
    this.section = ProjectSection.summary,
    this.tag,
  });

  final String projectId;
  final ProjectSection section;

  /// A feladatok / board szűrése egy címkére (az oldalmenü címkéiből).
  final String? tag;

  Future<void> _toggleArchive(
    BuildContext context,
    WidgetRef ref,
    Project p,
  ) async {
    final done = await setProjectArchived(
      context,
      ref,
      p,
      archived: !p.archived,
    );
    if (done && !p.archived && context.mounted) {
      context.go(AppRoutes.projects);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(projectId));
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (project == null) {
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.projectNotFound),
      );
    }

    final owner = project.isOwner(ref.watch(currentUidProvider));
    final wide = Breakpoints.isWide(context);
    final releasesOn = ref.watch(releasesEnabledProvider(projectId));
    // A board csak széles képernyőn van; telefonon a lista jelenik meg.
    final view = section == ProjectSection.board && !wide
        ? ProjectSection.tasks
        : section;
    final locked = view.isPro && !releasesOn;

    final uid = ref.watch(currentUidProvider);
    final mineOnly =
        project.isShared && ref.watch(assignedToMeProvider).contains(projectId);
    final doneTab =
        view == ProjectSection.tasks &&
        ref.watch(projectDoneTabProvider).contains(projectId);
    // Megosztott projektben szűrhető a rám bízott feladatokra; címkére
    // szűrve a címke is látszik (törölhető).
    final filters = <Widget>[
      if (project.isShared)
        FilterChip(
          key: const Key('assignedToMeFilter'),
          avatar: Icon(
            Icons.person_outline,
            size: 16,
            color: AppTheme.chipForeground(context, mineOnly),
          ),
          label: Text(l10n.taskAssignedToMe),
          labelStyle: TextStyle(
            color: AppTheme.chipForeground(context, mineOnly),
          ),
          showCheckmark: false,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          selected: mineOnly,
          onSelected: (v) =>
              ref.read(assignedToMeProvider.notifier).set(projectId, v),
        ),
      if (tag != null)
        InputChip(
          key: const Key('projectTagFilter'),
          avatar: const Icon(Icons.sell_outlined, size: 16),
          label: Text(tag!),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onDeleted: () =>
              context.go(AppRoutes.projectSection(projectId, view)),
        ),
    ];
    // A feladatok oldalán két szűrőgomb (mint az értesítéseknél): Nyitott
    // és Nemrég lezárt (a projekt lezárt feladatai, a legutóbbi elöl).
    Widget tab(bool done, String label, Key key) => ChoiceChip(
      key: key,
      label: Text(label),
      labelStyle: TextStyle(
        color: AppTheme.chipForeground(context, doneTab == done),
      ),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selected: doneTab == done,
      onSelected: (_) =>
          ref.read(projectDoneTabProvider.notifier).set(projectId, done),
    );
    final chips = <Widget>[
      if (view == ProjectSection.tasks) ...[
        tab(false, l10n.tasksTabOpen, const Key('projectOpenTab')),
        tab(
          true,
          l10n.tasksTabRecentlyDone,
          const Key('projectRecentlyDoneTab'),
        ),
      ],
      if (view != ProjectSection.roadmap) ...filters,
    ];
    // Nincs szakaszcím: a menü és a fejléc mutatja, hol vagy. A szűrők
    // balra igazítva.
    final header = <Widget>[
      if (chips.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(spacing: 8, runSpacing: 8, children: chips),
          ),
        ),
    ];
    final all = ref.watch(projectTasksProvider(projectId));
    final tasks = all.whenData(
      (list) => [
        for (final t in list)
          if ((!mineOnly || t.assigneeId == uid) &&
              (tag == null || t.tags.contains(tag)))
            t,
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        titleSpacing: wide ? null : 8,
        // A projekt neve, alatta / mellette az oldal neve (az összefoglalón
        // csak a projekt).
        title: ProjectBreadcrumb(
          project: project,
          subtitle: view == ProjectSection.summary
              ? null
              : projectSectionLabel(l10n, view),
          onBack: () => context.go(AppRoutes.project(projectId)),
        ),
        actions: appBarActions([
          // Egyetlen fogaskerék: a projekt beállításai (szerkesztés,
          // közreműködők, állapotok, archiválás).
          IconButton(
            key: const Key('projectSettings'),
            tooltip: l10n.projectSettingsTooltip,
            color: theme.colorScheme.primary,
            icon: const Icon(LucideIcons200.settings),
            onPressed: () => context.go(AppRoutes.projectSettings(projectId)),
          ),
        ]),
      ),
      floatingActionButton:
          project.locked ||
              locked ||
              view == ProjectSection.notes ||
              view == ProjectSection.roadmap
          ? null
          : FloatingActionButton(
              tooltip: l10n.taskNew,
              onPressed: () => showTaskEditor(context, projectId: projectId),
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
          if (project.readOnlyForMe && !project.archived)
            MaterialBanner(
              key: const Key('projectReadOnlyBanner'),
              leading: const Icon(Icons.lock_outline),
              content: Text(
                project.isTeamProject && project.readOnly
                    ? l10n.projectReadOnlyTeam
                    : !project.readOnly
                    ? l10n.projectReadOnlyGuest
                    : owner
                    ? l10n.projectReadOnlyOwner
                    : l10n.projectReadOnlyMember,
              ),
              actions: [
                if (owner && project.readOnly && !project.isTeamProject)
                  TextButton(
                    onPressed: () => showProRequired(
                      context,
                      l10n.proProjectLimit(
                        TierLimits.free.maxOwnedProjects ?? 0,
                      ),
                    ),
                    child: Text(l10n.proLearnMore),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          if (project.archived)
            MaterialBanner(
              content: Text(l10n.projectArchivedBanner),
              actions: [
                if (owner)
                  TextButton(
                    onPressed: () => _toggleArchive(context, ref, project),
                    child: Text(l10n.projectUnarchive),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          Expanded(
            child: locked
                ? EmptyState(
                    key: const Key('projectSectionLocked'),
                    icon: Icons.lock_outline,
                    title: l10n.proFeatureTitle,
                    message: l10n.proReleases,
                    action: FilledButton(
                      onPressed: () =>
                          showProRequired(context, l10n.proReleases),
                      child: Text(l10n.proLearnMore),
                    ),
                  )
                : switch (view) {
                    ProjectSection.summary => ProjectSummaryView(
                      key: const ValueKey('summary'),
                      project: project,
                    ),
                    ProjectSection.notes => ProjectNotesView(
                      key: const ValueKey('notes'),
                      project: project,
                    ),
                    ProjectSection.board => TaskBoard(
                      key: const ValueKey('board'),
                      tasks: tasks,
                      states: project.states,
                      projectId: projectId,
                      header: header,
                    ),
                    ProjectSection.releases => ReleaseBoard(
                      key: const ValueKey('releases'),
                      projectId: projectId,
                      tasks: tasks,
                      header: header,
                    ),
                    ProjectSection.roadmap => RoadmapView(
                      key: const ValueKey('roadmap'),
                      lanes: [
                        RoadmapLane(
                          project: project,
                          releases:
                              ref
                                  .watch(projectReleasesProvider(projectId))
                                  .value ??
                              const [],
                        ),
                      ],
                      progress: {
                        for (final r
                            in ref
                                    .watch(projectReleasesProvider(projectId))
                                    .value ??
                                const <Release>[])
                          r.id: ReleaseProgress.of(r.id, all.value ?? const []),
                      },
                      header: header,
                      showProjects: false,
                      listOnly: true,
                    ),
                    ProjectSection.tasks when doneTab => _RecentlyDoneList(
                      key: const ValueKey('done'),
                      tasks: tasks,
                      header: header,
                    ),
                    ProjectSection.tasks => TaskListView(
                      key: const ValueKey('tasks'),
                      tasks: tasks,
                      projectId: projectId,
                      emptyText: l10n.projectTasksEmpty,
                      header: header,
                      showQuickAdd: false,
                      showState: true,
                      showCompleted: false,
                    ),
                  },
          ),
        ],
      ),
    );
  }
}

/// Az oldal neve (oldalmenü, fejléc).
String projectSectionLabel(AppLocalizations l10n, ProjectSection s) =>
    switch (s) {
      ProjectSection.summary => l10n.projectSummary,
      ProjectSection.notes => l10n.projectNotes,
      ProjectSection.tasks => l10n.projectTasks,
      ProjectSection.board => l10n.viewBoard,
      ProjectSection.releases => l10n.viewReleases,
      ProjectSection.roadmap => l10n.viewRoadmap,
    };

/// A projekt lezárt feladatai, a legutóbb lezárt elöl, naponként.
class _RecentlyDoneList extends StatelessWidget {
  const _RecentlyDoneList({
    super.key,
    required this.tasks,
    required this.header,
  });

  final AsyncValue<List<TodoTask>> tasks;
  final List<Widget> header;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AsyncValueView(
      value: tasks,
      data: (all) {
        final done = RecentlyDoneScreen.sorted(all);
        return ListView(
          key: const Key('projectRecentlyDone'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            ...header,
            if (done.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    context.l10n.projectRecentlyDoneEmpty,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: AppFontSizes.taskListEmpty,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ...recentlyDoneTiles(context, done),
          ],
        );
      },
    );
  }
}
