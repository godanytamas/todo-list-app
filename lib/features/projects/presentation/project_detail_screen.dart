import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../notes/application/notes_providers.dart';
import '../../notes/presentation/widgets/note_card.dart';
import '../../sharing/presentation/project_sharing_actions.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/presentation/widgets/task_list_view.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import 'widgets/project_archive.dart';
import 'widgets/project_breadcrumb.dart';
import 'widgets/project_editor_dialog.dart';
import 'widgets/project_states_editor.dart';
import 'widgets/task_board.dart';

/// Projekt: felül a jegyzetek, alattuk a projekt feladatai (lista vagy
/// széles képernyőn board nézet).
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  Future<void> _edit(BuildContext context, WidgetRef ref, Project p) async {
    final draft = await showProjectEditor(context, initial: p);
    if (draft == null) return;
    unawaited(
      ref
          .read(projectsRepositoryProvider)
          .update(
            p.copyWith(
              name: draft.name,
              colorValue: draft.colorValue,
              iconKey: draft.iconKey,
            ),
          ),
    );
  }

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
    final color = Color(project.colorValue);

    Widget heading(String text, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 18,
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
    final toggle = wide ? ViewToggle(projectId: projectId) : null;
    final header = <Widget>[
      heading(l10n.projectNotes),
      NotesStrip(
        children: [
          for (final note in notes) NoteCard(note: note, color: color),
          if (!project.archived) NewNoteCard(projectId: projectId),
        ],
      ),
      const SizedBox(height: 20),
      heading(l10n.projectTasks, trailing: toggle),
    ];
    final tasks = ref.watch(projectTasksProvider(projectId));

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
          // Telefonon egy menübe kerülnek, hogy a fejléc elférjen.
          if (wide) ...[
            if (owner)
              IconButton(
                tooltip: l10n.commonEdit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(context, ref, project),
              ),
            IconButton(
              key: const Key('projectStates'),
              tooltip: l10n.projectStates,
              icon: const Icon(Icons.view_column_outlined),
              onPressed: () => editProjectStates(context, ref, project),
            ),
            IconButton(
              key: const Key('projectSettings'),
              tooltip: l10n.projectSettings,
              icon: Icon(
                project.isShared
                    ? Icons.group_outlined
                    : Icons.person_add_alt_outlined,
              ),
              onPressed: () => context.go(AppRoutes.projectSettings(projectId)),
            ),
            if (owner)
              IconButton(
                tooltip: project.archived
                    ? l10n.projectUnarchive
                    : l10n.projectArchive,
                icon: Icon(
                  project.archived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                onPressed: () => _toggleArchive(context, ref, project),
              ),
          ] else
            ActionsMenuButton(
              key: const Key('projectMenu'),
              actions: [
                if (owner)
                  MenuAction(
                    key: const Key('projectEdit'),
                    icon: Icons.edit_outlined,
                    label: l10n.commonEdit,
                    onSelected: () => _edit(context, ref, project),
                  ),
                MenuAction(
                  key: const Key('projectStates'),
                  icon: Icons.view_column_outlined,
                  label: l10n.projectStates,
                  onSelected: () =>
                      unawaited(editProjectStates(context, ref, project)),
                ),
                MenuAction(
                  key: const Key('projectSettings'),
                  icon: Icons.group_outlined,
                  label: l10n.projectSettings,
                  onSelected: () =>
                      context.go(AppRoutes.projectSettings(projectId)),
                ),
                if (owner)
                  MenuAction(
                    key: const Key('projectArchiveToggle'),
                    icon: project.archived
                        ? Icons.unarchive_outlined
                        : Icons.archive_outlined,
                    label: project.archived
                        ? l10n.projectUnarchive
                        : l10n.projectArchive,
                    onSelected: () => _toggleArchive(context, ref, project),
                  )
                else
                  MenuAction(
                    key: const Key('projectLeave'),
                    icon: Icons.logout,
                    label: l10n.shareLeave,
                    destructive: true,
                    onSelected: () =>
                        unawaited(leaveProjectFlow(context, ref, project)),
                  ),
              ],
            ),
        ]),
      ),
      floatingActionButton: project.archived
          ? null
          : FloatingActionButton(
              tooltip: l10n.taskNew,
              onPressed: () => showTaskEditor(context, projectId: projectId),
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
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
