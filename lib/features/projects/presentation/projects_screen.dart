import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../tasks/application/tasks_providers.dart';
import '../application/projects_providers.dart';
import 'widgets/project_card.dart';
import 'widgets/project_editor_dialog.dart';
import '../../goals/presentation/daily_goal_chip.dart';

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

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    final counts = ref.watch(openCountsProvider).byProject;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navProjects),
        actions: appBarActions([
          // Telefonon ikon, hogy a cím és a napi cél is elférjen.
          if (Breakpoints.isWide(context))
            FilterChip(
              label: Text(l10n.projectsArchivedFilter),
              labelStyle: TextStyle(
                color: AppTheme.chipForeground(context, _showArchived),
              ),
              checkmarkColor: AppTheme.chipForeground(context, _showArchived),
              selected: _showArchived,
              onSelected: (v) => setState(() => _showArchived = v),
            )
          else
            IconButton(
              tooltip: l10n.projectsArchivedFilter,
              isSelected: _showArchived,
              icon: const Icon(Icons.inventory_2_outlined),
              selectedIcon: const Icon(Icons.inventory_2),
              onPressed: () => setState(() => _showArchived = !_showArchived),
            ),
        ]),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(l10n.navNewProject),
      ),
      body: AsyncValueView(
        value: projects,
        data: (all) {
          final visible = all
              .where((p) => p.archived == _showArchived)
              .toList();
          if (visible.isEmpty) {
            return EmptyState(
              icon: _showArchived
                  ? Icons.inventory_2_outlined
                  : Icons.folder_open_outlined,
              title: _showArchived
                  ? l10n.projectsEmptyArchived
                  : l10n.projectsEmpty,
              message: _showArchived ? null : l10n.projectsEmptyMessage,
            );
          }
          return LayoutBuilder(
            builder: (context, c) {
              final columns = (c.maxWidth / 360).floor().clamp(1, 4);
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisExtent: 96,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: visible.length,
                itemBuilder: (context, i) {
                  final p = visible[i];
                  return ProjectCard(
                    project: p,
                    openCount: counts[p.id] ?? 0,
                    onTap: () => context.go(AppRoutes.project(p.id)),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
