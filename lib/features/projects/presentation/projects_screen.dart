import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../tasks/application/tasks_providers.dart';
import '../application/projects_providers.dart';
import 'widgets/project_card.dart';
import 'widgets/project_editor_dialog.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  bool _showArchived = false;

  Future<void> _create() async {
    final draft = await showProjectEditor(context);
    if (draft == null || !mounted) return;
    final id = ref.read(projectsRepositoryProvider).create(
          name: draft.name,
          colorValue: draft.colorValue,
          iconKey: draft.iconKey,
        );
    context.go(AppRoutes.project(id));
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    final counts = ref.watch(openCountsProvider).byProject;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Projektek'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilterChip(
              label: const Text('Archiváltak'),
              selected: _showArchived,
              onSelected: (v) => setState(() => _showArchived = v),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('Új projekt'),
      ),
      body: AsyncValueView(
        value: projects,
        data: (all) {
          final visible =
              all.where((p) => p.archived == _showArchived).toList();
          if (visible.isEmpty) {
            return EmptyState(
              icon: _showArchived
                  ? Icons.inventory_2_outlined
                  : Icons.folder_open_outlined,
              title: _showArchived
                  ? 'Nincs archivált projekt'
                  : 'Még nincs projekted',
              message: _showArchived
                  ? null
                  : 'Hozz létre egy projektet, és rendezd listákba a feladataidat.',
            );
          }
          return LayoutBuilder(
            builder: (context, c) {
              final columns = (c.maxWidth / 360).floor().clamp(1, 4);
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisExtent: 80,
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
