import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/breakpoints.dart';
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
import '../../goals/presentation/daily_goal_chip.dart';

/// Projekt: felül a mappák egymás mellett, alattuk a közvetlenül a
/// projektbe felvett feladatok. Egy mappát kiválasztva ugyanezen az oldalon
/// a mappa feladatai jelennek meg (a fejléc: vissza • projekt / mappa).
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId, this.listId});

  final String projectId;

  /// A kiválasztott mappa, vagy null: a projekt közvetlen feladatai.
  final String? listId;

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
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.projectNotFound),
      );
    }

    final lists = ref.watch(projectListsProvider(projectId)).value ?? const [];
    final counts = ref.watch(openCountsProvider).byList;
    final color = Color(project.colorValue);
    final folder = lists.where((l) => l.id == listId).firstOrNull;
    final folderId = folder?.id ?? '';

    Widget heading(String text, {IconData? icon}) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.titleSmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        // Telefonon fix térköz, hogy mappaváltáskor ne ugorjon a fejléc.
        titleSpacing: Breakpoints.isWide(context) ? null : 0,
        // Mappaváltáskor a fejléc animáltan cserélődik (beúszik).
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey('title-$folderId'),
            child: Row(
              children: [
                if (folder != null) ...[
                  IconButton(
                    key: const Key('folderBack'),
                    visualDensity: VisualDensity.compact,
                    tooltip: l10n.commonBack,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.go(AppRoutes.project(projectId)),
                  ),
                ],
                if (folder == null && !Breakpoints.isWide(context))
                  const SizedBox(width: 8),
                // Telefonon mappánál az ikon helyett a szövegnek adunk helyet.
                if (folder == null || Breakpoints.isWide(context)) ...[
                  ProjectAvatar(
                    colorValue: project.colorValue,
                    iconKey: project.iconKey,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                ],
                Flexible(
                  // Telefonon a morzsamenü két sorban: projekt fölött, mappa alatta.
                  child: folder != null && !Breakpoints.isWide(context)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${project.name} /',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(folder.name, overflow: TextOverflow.ellipsis),
                          ],
                        )
                      : Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: project.name),
                              if (folder != null) ...[
                                TextSpan(
                                  text: '  /  ',
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                TextSpan(text: folder.name),
                              ],
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                ),
              ],
            ),
          ),
        ),
        actions: appBarActions([
          // Telefonon egy menübe kerülnek, hogy a fejléc elférjen.
          if (Breakpoints.isWide(context)) ...[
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
          ] else
            PopupMenuButton<String>(
              onSelected: (v) => v == 'edit'
                  ? _edit(context, ref, project)
                  : _toggleArchive(context, ref, project),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(
                    project.archived
                        ? l10n.projectUnarchive
                        : l10n.projectArchive,
                  ),
                ),
              ],
            ),
        ]),
      ),
      floatingActionButton: project.archived
          ? null
          : FloatingActionButton(
              tooltip: l10n.taskNew,
              onPressed: () => showTaskEditor(
                context,
                projectId: projectId,
                listId: folderId,
              ),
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
              // Mappaváltáskor új lista (a kipipált feladatok is újraindulnak).
              key: ValueKey('tasks-$folderId'),
              tasks: folder == null
                  ? ref.watch(projectDirectTasksProvider(projectId))
                  : ref.watch(listTasksProvider(folderId)),
              projectId: projectId,
              listId: folderId,
              emptyText: folder == null
                  ? l10n.projectTasksEmpty
                  : l10n.listEmptyMessage,
              header: [
                heading(l10n.projectFolders),
                _Folders(
                  children: [
                    for (final list in lists)
                      _FolderCard(
                        list: list,
                        color: color,
                        openCount: counts[list.id] ?? 0,
                        selected: list.id == folderId,
                      ),
                    if (!project.archived) _NewFolderCard(projectId: projectId),
                  ],
                ),
                const SizedBox(height: 20),
                if (folder == null)
                  heading(l10n.projectTasks)
                else
                  heading(folder.name, icon: Icons.folder_open_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _folderWidth = 176.0;
const _folderHeight = 112.0;

/// A mappák elrendezése: széles képernyőn egymás mellett, több sorba
/// törve; telefonon egy vízszintesen görgethető sorban (carousel).
class _Folders extends StatelessWidget {
  const _Folders({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isWide(context)) {
      return Wrap(spacing: 10, runSpacing: 10, children: children);
    }
    return SizedBox(
      height: _folderHeight,
      child: ListView.separated(
        key: const Key('folderCarousel'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}

class _FolderCard extends ConsumerWidget {
  const _FolderCard({
    required this.list,
    required this.color,
    required this.openCount,
    required this.selected,
  });

  final ProjectList list;
  final Color color;
  final int openCount;

  /// Ez a mappa van megnyitva a projekt oldalán.
  final bool selected;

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
      height: _folderHeight,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: selected ? color.withValues(alpha: 0.14) : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: selected
              ? BorderSide(color: color, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          // A kiválasztott mappára újra kattintva vissza a projekthez.
          onTap: () => context.go(
            selected
                ? AppRoutes.project(list.projectId)
                : AppRoutes.list(list.projectId, list.id),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 2, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.folder_open_rounded
                          : Icons.folder_rounded,
                      color: color,
                      size: 28,
                    ),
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
      height: _folderHeight,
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
