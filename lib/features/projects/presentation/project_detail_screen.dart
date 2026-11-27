import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../tasks/application/tasks_providers.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import '../domain/project_list.dart';
import 'widgets/project_appearance.dart';
import 'widgets/project_editor_dialog.dart';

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

  Future<void> _addList(BuildContext context, WidgetRef ref) async {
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
    final project = ref.watch(projectProvider(projectId));
    final lists = ref.watch(projectListsProvider(projectId));
    final counts = ref.watch(openCountsProvider).byList;
    final l10n = context.l10n;

    if (project == null) {
      return Scaffold(
        appBar: AppBar(leading: shellMenuButton(context)),
        body: ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.projectNotFound),
      );
    }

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
          : FloatingActionButton.extended(
              onPressed: () => _addList(context, ref),
              icon: const Icon(Icons.playlist_add),
              label: Text(l10n.listNew),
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
            child: AsyncValueView(
              value: lists,
              data: (lists) => lists.isEmpty
                  ? EmptyState(
                      icon: Icons.list_alt_outlined,
                      title: l10n.listsEmpty,
                      message: l10n.listsEmptyMessage,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: lists.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _ListCard(
                        list: lists[i],
                        color: Color(project.colorValue),
                        openCount: counts[lists[i].id] ?? 0,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListCard extends ConsumerWidget {
  const _ListCard({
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
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        leading: Icon(Icons.format_list_bulleted_rounded, color: color),
        title: Text(list.name, style: theme.textTheme.titleMedium),
        subtitle: Text(context.l10n.projectOpenTasks(openCount)),
        onTap: () => context.go(AppRoutes.list(list.projectId, list.id)),
        trailing: PopupMenuButton<String>(
          onSelected: (v) =>
              v == 'rename' ? _rename(context, ref) : _delete(context, ref),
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
      ),
    );
  }
}
