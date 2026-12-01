import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/actions_menu.dart';
import '../../../core/theme/app_theme.dart';

import '../../../core/widgets/blob_decoration.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/presentation/widgets/task_list_view.dart';
import '../application/folder_lock_providers.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import '../domain/project_list.dart';
import 'widgets/folder_lock_ui.dart';
import 'widgets/project_states_editor.dart';
import 'widgets/task_board.dart';
import 'widgets/project_appearance.dart';
import 'widgets/project_archive.dart';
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

    final lists = ref.watch(projectListsProvider(projectId)).value ?? const [];
    final active = lists.where((l) => !l.archived).toList();
    final archived = lists.where((l) => l.archived).toList();
    final counts = ref.watch(openCountsProvider).byList;
    final color = Color(project.colorValue);
    final folder = lists.where((l) => l.id == listId).firstOrNull;
    final folderId = folder?.id ?? '';
    final unlocked = ref.watch(unlockedFoldersProvider);
    // A megnyitott mappa zárolva van, és még nincs feloldva.
    final folderLocked =
        folder != null && folder.isLocked && !unlocked.contains(folder.id);
    final folderArchived = folder?.archived ?? false;
    // Az archivált mappák lenyitva (vagy egy archivált mappa van megnyitva).
    final showArchived =
        folderArchived ||
        ref.watch(_expandedArchiveProvider).contains(projectId);

    Widget heading(String text, {IconData? icon, Widget? trailing}) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 21),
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
      heading(l10n.projectFolders),
      _Folders(
        children: [
          for (final list in active)
            _FolderCard(
              list: list,
              color: color,
              openCount: counts[list.id] ?? 0,
              selected: list.id == folderId,
            ),
          if (!project.archived) _NewFolderCard(projectId: projectId),
          if (archived.isNotEmpty)
            _ArchivedFoldersCard(
              count: archived.length,
              expanded: showArchived,
              onTap: folderArchived
                  ? null
                  : () => ref
                        .read(_expandedArchiveProvider.notifier)
                        .toggle(projectId),
            ),
          if (showArchived)
            for (final list in archived)
              _FolderCard(
                list: list,
                color: color,
                openCount: counts[list.id] ?? 0,
                selected: list.id == folderId,
              ),
        ],
      ),
      const SizedBox(height: 20),
      if (folder == null)
        heading(l10n.projectTasks, trailing: toggle)
      else
        heading(
          folder.name,
          icon: Icons.folder_open_rounded,
          trailing: folderLocked ? null : toggle,
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        // Telefonon fix térköz, hogy mappaváltáskor ne ugorjon a fejléc.
        titleSpacing: Breakpoints.isWide(context) ? null : 8,
        title: _ProjectTitle(
          project: project,
          folderName: folder?.name,
          onBack: () => context.go(AppRoutes.project(projectId)),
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
              key: const Key('projectStates'),
              tooltip: l10n.projectStates,
              icon: const Icon(Icons.view_column_outlined),
              onPressed: () => editProjectStates(context, ref, project),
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
            ActionsMenuButton(
              key: const Key('projectMenu'),
              actions: [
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
                  key: const Key('projectArchiveToggle'),
                  icon: project.archived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  label: project.archived
                      ? l10n.projectUnarchive
                      : l10n.projectArchive,
                  onSelected: () => _toggleArchive(context, ref, project),
                ),
              ],
            ),
        ]),
      ),
      floatingActionButton: project.archived || folderLocked || folderArchived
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
            )
          else if (folderArchived)
            MaterialBanner(
              key: const Key('folderArchivedBanner'),
              content: Text(l10n.listArchivedBanner),
              actions: [
                TextButton(
                  onPressed: () => restoreFolder(context, ref, folder!),
                  child: Text(l10n.listRestore),
                ),
              ],
            ),
          Expanded(
            child: folderLocked
                ? ListView(
                    key: ValueKey('locked-$folderId'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      ...header,
                      LockedFolderView(list: folder),
                    ],
                  )
                : board
                ? TaskBoard(
                    key: ValueKey('board-$folderId'),
                    tasks: folder == null
                        ? ref.watch(projectDirectTasksProvider(projectId))
                        : ref.watch(listTasksProvider(folderId)),
                    states: project.states,
                    projectId: projectId,
                    listId: folderId,
                    header: header,
                  )
                : TaskListView(
                    // Mappaváltáskor új lista (a kipipált feladatok is
                    // újraindulnak).
                    key: ValueKey('tasks-$folderId'),
                    tasks: folder == null
                        ? ref.watch(projectDirectTasksProvider(projectId))
                        : ref.watch(listTasksProvider(folderId)),
                    projectId: projectId,
                    listId: folderId,
                    emptyText: folder == null
                        ? l10n.projectTasksEmpty
                        : l10n.listEmptyMessage,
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

/// Azok a projektek, amelyeknél az archivált mappák le vannak nyitva.
final _expandedArchiveProvider =
    NotifierProvider<_ExpandedArchive, Set<String>>(_ExpandedArchive.new);

class _ExpandedArchive extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String projectId) => state = state.contains(projectId)
      ? ({...state}..remove(projectId))
      : {...state, projectId};
}

/// Mappa archiválása megerősítés után; ha vannak benne nyitott feladatok,
/// arra külön figyelmeztet.
Future<void> archiveFolder(
  BuildContext context,
  WidgetRef ref,
  ProjectList list, {
  required int openCount,
}) async {
  final l10n = context.l10n;
  final ok = await showConfirmDialog(
    context,
    title: l10n.listArchiveTitle,
    message: [
      l10n.listArchiveMessage(list.name),
      if (openCount > 0) l10n.listArchiveOpenTasks(openCount),
    ].join('\n\n'),
    confirmLabel: l10n.listArchive,
    cancelLabel: l10n.commonCancel,
    destructive: openCount > 0,
  );
  if (!ok || !context.mounted) return;
  unawaited(ref.read(listsRepositoryProvider).setArchived(list.id, true));
  showSnack(context, l10n.listArchivedSnack);
  // A megnyitott mappa archiválásakor vissza a projekthez.
  final router = GoRouter.of(context);
  final here = router.routerDelegate.currentConfiguration.uri.path;
  if (here == AppRoutes.list(list.projectId, list.id)) {
    router.go(AppRoutes.project(list.projectId));
  }
}

void restoreFolder(BuildContext context, WidgetRef ref, ProjectList list) {
  unawaited(ref.read(listsRepositoryProvider).setArchived(list.id, false));
  showSnack(context, context.l10n.listRestoredSnack);
}

/// Az archivált mappák lenyitása / becsukása a mappák sorában.
class _ArchivedFoldersCard extends StatelessWidget {
  const _ArchivedFoldersCard({
    required this.count,
    required this.expanded,
    required this.onTap,
  });

  final int count;
  final bool expanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: _folderWidth,
      height: _folderHeight,
      child: OutlinedButton(
        key: const Key('archivedFoldersToggle'),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: scheme.outlineVariant),
          foregroundColor: scheme.onSurfaceVariant,
          backgroundColor: expanded ? scheme.surfaceContainer : null,
        ),
        onPressed: onTap ?? () {},
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              expanded ? Icons.unarchive_outlined : Icons.inventory_2_outlined,
            ),
            const SizedBox(height: 6),
            Text(context.l10n.listArchivedFolders(count)),
          ],
        ),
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
    if (list.isLocked) {
      // A mappakulcs se maradjon meg (eszközön, letétben).
      unawaited(ref.read(folderKeyStoreProvider).delete(list.id));
      unawaited(
        ref
            .read(folderResetServiceProvider)
            .escrow(list.id, null)
            .catchError((Object _) {}),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = Theme.of(context);
    final unlocked = ref.watch(unlockedFoldersProvider).contains(list.id);
    // Zárolt, és ebben a munkamenetben még nincs feloldva.
    final closed = list.isLocked && !unlocked;
    final l10n = context.l10n;
    // A megnyitott mappa teli, a projekt színével, díszítő folttal.
    final fg = selected ? onColor(color) : null;
    final theme = fg == null
        ? base
        : base.copyWith(
            colorScheme: base.colorScheme.copyWith(
              onSurface: fg,
              onSurfaceVariant: fg.withValues(alpha: 0.8),
            ),
            iconTheme: IconThemeData(color: fg),
            textTheme: base.textTheme.apply(bodyColor: fg, displayColor: fg),
          );
    return SizedBox(
      width: _folderWidth,
      height: _folderHeight,
      child: Theme(
        data: theme,
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          // Nem kiválasztva ugyanez a stílus, halványan.
          color: selected
              ? color
              : Color.alphaBlend(
                  color.withValues(alpha: 0.14),
                  base.colorScheme.surfaceContainerLowest,
                ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          ),
          child: Stack(
            children: [
              BlobDecoration(
                color: selected
                    ? Colors.black.withValues(alpha: 0.12)
                    : color.withValues(alpha: 0.12),
                secondary: selected
                    ? Colors.white.withValues(alpha: 0.25)
                    : color.withValues(alpha: 0.18),
                seed: list.name.hashCode,
                scale: 1.3,
              ),
              InkWell(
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
                            color: fg ?? color,
                            size: 28,
                          ),
                          if (list.archived) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.inventory_2_outlined,
                              key: Key('folderArchivedIcon-${list.id}'),
                              size: 18,
                              color: fg ?? color,
                            ),
                          ],
                          if (list.isLocked) ...[
                            const SizedBox(width: 4),
                            Icon(
                              closed
                                  ? Icons.lock_rounded
                                  : Icons.lock_open_rounded,
                              key: Key('folderLockIcon-${list.id}'),
                              size: 18,
                              color: fg ?? color,
                            ),
                          ],
                          const Spacer(),
                          Theme(
                            // A menü a normál témát kapja (a kártya fehér szövege nélkül).
                            data: base,
                            child: ActionsMenuButton(
                              key: Key('folderMenu-${list.id}'),
                              iconColor: fg,
                              iconSize: 20,
                              // Zárolt mappán csak feloldás után lehet
                              // átnevezni, törölni és a jelszót módosítani.
                              actions: [
                                if (!closed) ...[
                                  MenuAction(
                                    key: const Key('folderRename'),
                                    icon: Icons.edit_outlined,
                                    label: l10n.commonRename,
                                    onSelected: () =>
                                        unawaited(_rename(context, ref)),
                                  ),
                                  if (list.archived)
                                    MenuAction(
                                      key: const Key('folderRestore'),
                                      icon: Icons.unarchive_outlined,
                                      label: l10n.listRestore,
                                      onSelected: () =>
                                          restoreFolder(context, ref, list),
                                    )
                                  else
                                    MenuAction(
                                      key: const Key('folderArchive'),
                                      icon: Icons.archive_outlined,
                                      label: l10n.listArchive,
                                      onSelected: () => unawaited(
                                        archiveFolder(
                                          context,
                                          ref,
                                          list,
                                          openCount: openCount,
                                        ),
                                      ),
                                    ),
                                  MenuAction(
                                    key: const Key('folderDelete'),
                                    icon: Icons.delete_outline,
                                    label: l10n.commonDelete,
                                    destructive: true,
                                    onSelected: () =>
                                        unawaited(_delete(context, ref)),
                                  ),
                                ],
                                if (!list.isLocked)
                                  MenuAction(
                                    key: const Key('folderSetPassword'),
                                    icon: Icons.lock_outline_rounded,
                                    label: l10n.folderSetPassword,
                                    onSelected: () => unawaited(
                                      setFolderPassword(context, ref, list),
                                    ),
                                  )
                                else if (closed)
                                  MenuAction(
                                    key: const Key('folderOpen'),
                                    icon: Icons.lock_open_rounded,
                                    label: l10n.folderUnlock,
                                    onSelected: () => context.go(
                                      AppRoutes.list(list.projectId, list.id),
                                    ),
                                  )
                                else ...[
                                  MenuAction(
                                    key: const Key('folderChangePassword'),
                                    icon: Icons.password_rounded,
                                    label: l10n.folderChangePassword,
                                    onSelected: () => unawaited(
                                      setFolderPassword(context, ref, list),
                                    ),
                                  ),
                                  MenuAction(
                                    key: const Key('folderRemovePassword'),
                                    icon: Icons.no_encryption_outlined,
                                    label: l10n.folderRemovePassword,
                                    onSelected: () => unawaited(
                                      removeFolderPassword(ref, list),
                                    ),
                                  ),
                                  MenuAction(
                                    key: const Key('folderLockNow'),
                                    icon: Icons.lock_rounded,
                                    label: l10n.folderLockNow,
                                    onSelected: () => ref
                                        .read(folderKeysProvider.notifier)
                                        .lock(list.id),
                                  ),
                                ],
                              ],
                            ),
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
                        closed
                            ? l10n.folderLockedCount
                            : l10n.projectOpenTasks(openCount),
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
            ],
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

/// A projekt oldal fejléce: [vissza] • ikon Projekt / Mappa.
///
/// Mappa kiválasztásakor a vissza nyíl balról becsúszik, a projekt ikonja
/// és neve vele együtt jobbra csúszik, és közben megjelenik a „/ mappa”
/// rész. Telefonon a mappa neve a projekt alatt jelenik meg, és az ikon
/// helyet ad neki.
class _ProjectTitle extends StatefulWidget {
  const _ProjectTitle({
    required this.project,
    required this.folderName,
    required this.onBack,
  });

  final Project project;
  final String? folderName;
  final VoidCallback onBack;

  @override
  State<_ProjectTitle> createState() => _ProjectTitleState();
}

class _ProjectTitleState extends State<_ProjectTitle>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: widget.folderName == null ? 0 : 1,
  );
  late final _anim = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  /// Visszalépéskor is látszik a mappa neve, amíg el nem tűnik.
  late String _lastFolder = widget.folderName ?? '';

  @override
  void didUpdateWidget(_ProjectTitle old) {
    super.didUpdateWidget(old);
    final name = widget.folderName;
    if (name != null) {
      _lastFolder = name;
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = Breakpoints.isWide(context);
    final p = widget.project;
    final muted = theme.colorScheme.onSurfaceVariant;

    // A vissza gomb: a szélessége nő (ettől csúszik jobbra a többi), és
    // közben balról becsúszik.
    final back = SizeTransition(
      sizeFactor: _anim,
      axis: Axis.horizontal,
      alignment: AlignmentDirectional.centerEnd,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(_anim),
        child: FadeTransition(
          opacity: _anim,
          child: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              key: const Key('folderBack'),
              visualDensity: VisualDensity.compact,
              tooltip: context.l10n.commonBack,
              icon: const Icon(Icons.arrow_back),
              onPressed: widget.folderName == null ? null : widget.onBack,
            ),
          ),
        ),
      ),
    );

    // A mappa neve: mappáról mappára váltáskor áttűnik.
    final folderText = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      child: Text(
        _lastFolder,
        key: ValueKey(_lastFolder),
        overflow: TextOverflow.ellipsis,
      ),
    );

    final avatar = ProjectAvatar(
      colorValue: p.colorValue,
      iconKey: p.iconKey,
      size: 32,
    );

    if (wide) {
      return Row(
        children: [
          back,
          avatar,
          const SizedBox(width: 12),
          Flexible(child: Text(p.name, overflow: TextOverflow.ellipsis)),
          // „/ mappa”: kinyílik a projektnév után.
          Flexible(
            child: SizeTransition(
              sizeFactor: _anim,
              axis: Axis.horizontal,
              alignment: AlignmentDirectional.centerStart,
              child: FadeTransition(
                opacity: _anim,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('  /  ', style: TextStyle(color: muted)),
                    Flexible(child: folderText),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Telefon: a mappa neve a projekt alatt, az ikon helyet ad.
    return Row(
      children: [
        back,
        SizeTransition(
          sizeFactor: ReverseAnimation(_anim),
          axis: Axis.horizontal,
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: avatar,
          ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, overflow: TextOverflow.ellipsis),
              SizeTransition(
                sizeFactor: _anim,
                alignment: Alignment.topCenter,
                child: FadeTransition(
                  opacity: _anim,
                  child: DefaultTextStyle.merge(
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    child: Row(
                      children: [
                        const Text('/ '),
                        Expanded(child: folderText),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
