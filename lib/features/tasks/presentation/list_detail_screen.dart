import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../projects/application/projects_providers.dart';
import '../application/tasks_providers.dart';
import 'widgets/task_editor_sheet.dart';
import 'widgets/task_list_view.dart';

/// Egy mappa feladatai.
class ListDetailScreen extends ConsumerWidget {
  const ListDetailScreen({
    super.key,
    required this.projectId,
    required this.listId,
  });

  final String projectId;
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final project = ref.watch(projectProvider(projectId));
    final lists = ref.watch(projectListsProvider(projectId)).value;
    final list = lists?.where((l) => l.id == listId).firstOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(
              Icons.folder_rounded,
              color: project == null ? null : Color(project.colorValue),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(list?.name ?? '', overflow: TextOverflow.ellipsis),
                  if (project != null)
                    Text(
                      project.name,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Color(project.colorValue),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.taskNew,
        onPressed: () =>
            showTaskEditor(context, projectId: projectId, listId: listId),
        child: const Icon(Icons.add),
      ),
      body: TaskListView(
        tasks: ref.watch(listTasksProvider(listId)),
        projectId: projectId,
        listId: listId,
        emptyText: l10n.listEmptyMessage,
      ),
    );
  }
}
