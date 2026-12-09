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
import '../../notes/application/notes_providers.dart';
import '../../notes/presentation/widgets/note_card.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/presentation/widgets/task_list_view.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import 'widgets/project_archive.dart';
import 'widgets/project_breadcrumb.dart';
import 'widgets/task_board.dart';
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

/// Projekt: felül a jegyzetek, alattuk a projekt feladatai (lista vagy
/// széles képernyőn board nézet).
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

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
    final notes = ref.watch(projectNotesProvider(projectId)).value ?? const [];
    final archivedNotes =
        ref.watch(archivedNotesProvider(projectId)).value?.length ?? 0;
    final color = Color(project.colorValue);

    Widget heading(String text, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: AppFontSizes.pageTitle,
                fontWeight: FontWeight.w500,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );

    // Board nézet csak széles képernyőn (desktop, web, tablet).
    final wide = Breakpoints.isWide(context);
    final board = wide && ref.watch(boardViewProvider).contains(projectId);
    final uid = ref.watch(currentUidProvider);
    final mineOnly =
        project.isShared && ref.watch(assignedToMeProvider).contains(projectId);
    // Megosztott projektben szűrhető a rám bízott feladatokra.
    final filter = project.isShared
        ? FilterChip(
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
          )
        : null;
    final toggle = filter == null && !wide
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              ?filter,
              if (wide) ViewToggle(projectId: projectId),
            ],
          );
    final header = <Widget>[
      heading(l10n.projectNotes),
      NotesStrip(
        children: [
          for (final note in notes) NoteCard(note: note, color: color),
          if (!project.locked) NewNoteCard(projectId: projectId),
        ],
      ),
      if (archivedNotes > 0)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextButton.icon(
              key: const Key('archivedNotesLink'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.onSurfaceVariant,
              ),
              onPressed: () => context.go(AppRoutes.archivedNotes(projectId)),
              icon: const Icon(Icons.archive_outlined, size: 18),
              label: Text(l10n.notesArchivedLink(archivedNotes)),
            ),
          ),
        ),
      const SizedBox(height: 20),
      heading(l10n.projectTasks, trailing: toggle),
    ];
    final all = ref.watch(projectTasksProvider(projectId));
    final tasks = mineOnly
        ? all.whenData(
            (list) => [
              for (final t in list)
                if (t.assigneeId == uid) t,
            ],
          )
        : all;

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        titleSpacing: wide ? null : 8,
        title: ProjectBreadcrumb(
          project: project,
          subtitle: null,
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
      floatingActionButton: project.locked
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
            child: board
                ? TaskBoard(
                    key: const ValueKey('board'),
                    tasks: tasks,
                    states: project.states,
                    projectId: projectId,
                    header: header,
                  )
                : TaskListView(
                    key: const ValueKey('tasks'),
                    tasks: tasks,
                    projectId: projectId,
                    emptyText: l10n.projectTasksEmpty,
                    header: header,
                    showQuickAdd: false,
                    showState: true,
                  ),
          ),
        ],
      ),
    );
  }
}
