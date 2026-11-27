import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/presentation/widgets/task_list_view.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import '../domain/project_list.dart';
import 'widgets/project_appearance.dart';
import 'widgets/project_editor_dialog.dart';

/// Projekt: felül a mappák egymás mellett, alattuk a közvetlenül a
/// projektbe felvett feladatok.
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

  void _toggleArchive(BuildContext context, WidgetRef ref, Project p) {
    unawaited(
      ref.read(projectsRepositoryProvider).setArchived(p.id, !p.archived),
    );
    showSnack(
      context,
      p.archived
          ? context.l10n.projectRestoredSnack
          : context.l10n.projectArchivedSnack,
    );
    if (!p.archived) context.go(AppRoutes.projects);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(projectProvider(projectId));
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (project == null) {
      return Scaffold(
        appBar: AppBar(leading: shellMenuButton(context)),
        body: ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.projectNotFound),
      );
    }

    final lists = ref.watch(projectListsProvider(projectId)).value ?? const [];
    final counts = ref.watch(openCountsProvider).byList;
    final color = Color(project.colorValue);

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Row(
          children: [
            ProjectAvatar(
              colorValue: project.colorValue,
              iconKey: project.iconKey,
              size: 32,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(project.name, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.commonEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, ref, project),
          ),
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
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: project.archived
          ? null
          : FloatingActionButton(
              tooltip: l10n.taskNew,
              onPressed: () =>
                  showTaskEditor(context, projectId: projectId, listId: ''),
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
          if (project.archived)
            MaterialBanner(
              content: Text(l10n.projectArchivedBanner),
              actions: [
                TextButton(
                  onPressed: () => _toggleArchive(context, ref, project),
                  child: Text(l10n.projectUnarchive),
                ),
              ],
            ),
          Expanded(
            child: TaskListView(
              tasks: ref.watch(projectDirectTasksProvider(projectId)),
              projectId: projectId,
              listId: '',
              emptyText: l10n.projectTasksEmpty,
              header: [
                heading(l10n.projectFolders),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final list in lists)
                      _FolderCard(
                        list: list,
                        color: color,
                        openCount: counts[list.id] ?? 0,
                      ),
                    if (!project.archived) _NewFolderCard(projectId: projectId),
                  ],
                ),
                const SizedBox(height: 20),
                heading(l10n.projectTasks),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _folderWidth = 176.0;

class _FolderCard extends ConsumerWidget {
  const _FolderCard({
    required this.list,
    required this.color,
    required this.openCount,
  });

  final ProjectList list;
  final Color color;
  final int openCount;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final name = await showTextInputDialog(
      context,
      title: context.l10n.listRenameTitle,
      initialValue: list.name,
    );
    if (name == null) return;
    unawaited(ref.read(listsRepositoryProvider).rename(list.id, name));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: context.l10n.listDeleteTitle,
      message: context.l10n.listDeleteMessage(list.name),
      confirmLabel: context.l10n.commonDelete,
      cancelLabel: context.l10n.commonCancel,
    );
    if (!ok) return;
    unawaited(ref.read(tasksRepositoryProvider).deleteByList(list.id));
    unawaited(ref.read(listsRepositoryProvider).delete(list.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SizedBox(
      width: _folderWidth,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(AppRoutes.list(list.projectId, list.id)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 2, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.folder_rounded, color: color, size: 28),
                    const Spacer(),
                    PopupMenuButton<String>(
                      iconSize: 20,
                      onSelected: (v) => v == 'rename'
                          ? _rename(context, ref)
                          : _delete(context, ref),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'rename',
                          child: Text(context.l10n.commonRename),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(context.l10n.commonDelete),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  list.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  context.l10n.projectOpenTasks(openCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewFolderCard extends ConsumerWidget {
  const _NewFolderCard({required this.projectId});

  final String projectId;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = await showTextInputDialog(
      context,
      title: context.l10n.listNew,
      hint: context.l10n.listNameHint,
      confirmLabel: context.l10n.commonCreate,
    );
    if (name == null) return;
    ref.read(listsRepositoryProvider).create(projectId: projectId, name: name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: _folderWidth,
      height: 104,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: scheme.outlineVariant),
          foregroundColor: scheme.onSurfaceVariant,
        ),
        onPressed: () => _add(context, ref),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.create_new_folder_outlined),
            const SizedBox(height: 6),
            Text(context.l10n.listNew),
          ],
        ),
      ),
    );
  }
}
