import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../navigation/presentation/app_shell.dart';
import '../application/project_stats.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import 'widgets/project_archive.dart';
import 'widgets/project_editor_dialog.dart';
import 'widgets/project_row.dart';
import '../../goals/presentation/daily_goal_chip.dart';

/// Projektek: lista a fontosabb adatokkal (mappák, feladatok, utolsó
/// módosítás); az archiváltak alul, lenyitható szakaszban.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  bool _showArchived = false;

  Future<void> _create() async {
    final id = await createProjectFlow(context, ref);
    if (id == null || !mounted) return;
    context.go(AppRoutes.project(id));
  }

  List<MenuAction> _actions(Project p) {
    final l10n = context.l10n;
    return [
      if (p.archived)
        MenuAction(
          key: Key('projectRestore-${p.id}'),
          icon: Icons.unarchive_outlined,
          label: l10n.projectUnarchive,
          onSelected: () =>
              unawaited(setProjectArchived(context, ref, p, archived: false)),
        )
      else
        MenuAction(
          key: Key('projectArchive-${p.id}'),
          icon: Icons.archive_outlined,
          label: l10n.projectArchive,
          onSelected: () =>
              unawaited(setProjectArchived(context, ref, p, archived: true)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    final stats = ref.watch(projectStatsProvider);
    final l10n = context.l10n;
    final wide = Breakpoints.isWide(context);

    Widget row(Project p) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ProjectRow(
        project: p,
        stats: stats[p.id] ?? const ProjectStats(),
        wide: wide,
        onTap: () => context.go(AppRoutes.project(p.id)),
        actions: _actions(p),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navProjects),
        actions: appBarActions(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(l10n.navNewProject),
      ),
      body: AsyncValueView(
        value: projects,
        data: (all) {
          final active = all.where((p) => !p.archived).toList();
          final archived = all.where((p) => p.archived).toList();
          if (all.isEmpty) {
            return EmptyState(
              icon: Icons.folder_open_outlined,
              title: l10n.projectsEmpty,
              message: l10n.projectsEmptyMessage,
            );
          }
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                key: const Key('projectList'),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  if (wide && active.isNotEmpty) const ProjectListHeader(),
                  if (active.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        l10n.projectsEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final p in active) row(p),
                  if (archived.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ArchivedToggle(
                      count: archived.length,
                      expanded: _showArchived,
                      onTap: () =>
                          setState(() => _showArchived = !_showArchived),
                    ),
                    if (_showArchived) ...[
                      const SizedBox(height: 8),
                      for (final p in archived) row(p),
                    ],
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Az archivált projektek lenyitója a lista alján.
class _ArchivedToggle extends StatelessWidget {
  const _ArchivedToggle({
    required this.count,
    required this.expanded,
    required this.onTap,
  });

  final int count;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextButton.icon(
      key: const Key('archivedProjectsToggle'),
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurfaceVariant,
        alignment: Alignment.centerLeft,
      ),
      onPressed: onTap,
      icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
      label: Text(context.l10n.projectsArchivedSection(count)),
    );
  }
}
