import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../projects/application/projects_providers.dart';
import '../application/tasks_providers.dart';
import 'widgets/task_editor_sheet.dart';
import 'widgets/task_tile.dart';

/// Egy lista feladatai: gyors hozzáadás, nyitott és elvégzett feladatok.
class ListDetailScreen extends ConsumerStatefulWidget {
  const ListDetailScreen({
    super.key,
    required this.projectId,
    required this.listId,
  });

  final String projectId;
  final String listId;

  @override
  ConsumerState<ListDetailScreen> createState() => _ListDetailScreenState();
}

class _ListDetailScreenState extends ConsumerState<ListDetailScreen> {
  final _quickAdd = TextEditingController();
  bool _showDone = false;

  @override
  void dispose() {
    _quickAdd.dispose();
    super.dispose();
  }

  void _openEditor({String title = ''}) {
    showTaskEditor(
      context,
      projectId: widget.projectId,
      listId: widget.listId,
      initialTitle: title,
    );
    _quickAdd.clear();
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(projectProvider(widget.projectId));
    final lists = ref.watch(projectListsProvider(widget.projectId)).value;
    final list = lists?.where((l) => l.id == widget.listId).firstOrNull;
    final tasks = ref.watch(listTasksProvider(widget.listId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(list?.name ?? ''),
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
      floatingActionButton: FloatingActionButton(
        tooltip: 'Új feladat',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _quickAdd,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Új feladat gyors hozzáadása…',
                prefixIcon: Icon(Icons.add_task),
              ),
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _openEditor(title: v.trim());
              },
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: tasks,
              data: (all) {
                final open = all.where((t) => !t.isDone).toList();
                final done = all.where((t) => t.isDone).toList();
                if (all.isEmpty) {
                  return const EmptyState(
                    icon: Icons.task_alt,
                    title: 'Üres lista',
                    message: 'Adj hozzá egy feladatot vagy emlékeztetőt.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: [
                    for (final t in open)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TaskTile(key: ValueKey(t.id), task: t),
                      ),
                    if (open.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('Minden feladat kész! 🎉')),
                      ),
                    if (done.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => setState(() => _showDone = !_showDone),
                        icon: Icon(
                          _showDone ? Icons.expand_less : Icons.expand_more,
                        ),
                        label: Text('Elvégzett (${done.length})'),
                      ),
                    if (_showDone)
                      for (final t in done)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TaskTile(key: ValueKey(t.id), task: t),
                        ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
