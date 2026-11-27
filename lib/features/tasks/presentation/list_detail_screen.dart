import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../projects/application/projects_providers.dart';
import '../application/task_sorting.dart';
import '../application/tasks_providers.dart';
import '../domain/todo_task.dart';
import 'widgets/completed_section.dart';
import 'widgets/task_editor_sheet.dart';
import 'widgets/task_tile.dart';

/// Egy lista feladatai: gyors hozzáadás, nyitott feladatok, alul pedig a
/// lenyitható „Lezárt feladatok” szekció.
///
/// Az ezen a képernyőn kipipált feladatok a helyükön maradnak (áthúzva),
/// és csak a képernyő elhagyása után kerülnek át a lezártak közé.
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

  /// Az ezen a képernyőn kipipált feladatok azonosítói.
  final _justCompleted = <String>{};

  @override
  void dispose() {
    _quickAdd.dispose();
    super.dispose();
  }

  void _onDoneChanged(TodoTask task, bool done) {
    setState(() {
      if (done) {
        _justCompleted.add(task.id);
      } else {
        _justCompleted.remove(task.id);
      }
    });
  }

  void _openEditor({String title = ''}) {
    showTaskEditor(
      context,
      projectId: widget.projectId,
      listId: widget.listId,
      initialTitle: title,
      onDoneChanged: _onDoneChanged,
    );
    _quickAdd.clear();
  }

  Widget _tile(TodoTask t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TaskTile(
      key: ValueKey(t.id),
      task: t,
      onDoneChanged: _onDoneChanged,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
        tooltip: l10n.taskNew,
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
              decoration: InputDecoration(
                hintText: l10n.taskQuickAdd,
                prefixIcon: const Icon(Icons.add_task),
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
                bool visibleAsOpen(TodoTask t) =>
                    !t.isDone || _justCompleted.contains(t.id);
                final open = all.where(visibleAsOpen).toList()
                  ..sort(TaskSorting.compareIgnoringDone);
                final done = all.where((t) => !visibleAsOpen(t)).toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: [
                    if (all.isEmpty)
                      EmptyState(
                        icon: Icons.task_alt,
                        title: l10n.listEmpty,
                        message: l10n.listEmptyMessage,
                      )
                    else if (open.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text(l10n.listAllDone)),
                      ),
                    for (final t in open) _tile(t),
                    const SizedBox(height: 8),
                    CompletedSection(
                      count: done.length,
                      children: [for (final t in done) _tile(t)],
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
