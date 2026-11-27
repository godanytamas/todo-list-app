import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../application/task_sorting.dart';
import '../../domain/todo_task.dart';
import 'completed_section.dart';
import 'task_editor_sheet.dart';
import 'task_tile.dart';

/// Feladatlista gyors hozzáadással, nyitott feladatokkal és alul a
/// lenyitható „Lezárt feladatok” szekcióval. Mappában, közvetlenül a
/// projektben és a gyors listán is ezt használjuk.
///
/// Az itt kipipált feladatok áthúzva a helyükön maradnak, és csak a
/// képernyő elhagyása után kerülnek a lezártak közé.
class TaskListView extends ConsumerStatefulWidget {
  const TaskListView({
    super.key,
    required this.tasks,
    required this.projectId,
    required this.listId,
    required this.emptyText,
    this.header = const [],
  });

  final AsyncValue<List<TodoTask>> tasks;

  /// Ide kerülnek az új feladatok (üres = projekt nélkül / mappa nélkül).
  final String projectId;
  final String listId;
  final String emptyText;

  /// A lista fölé kerülő elemek (pl. mappák).
  final List<Widget> header;

  @override
  ConsumerState<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends ConsumerState<TaskListView> {
  final _quickAdd = TextEditingController();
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

  void _openEditor(String title) {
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
    final theme = Theme.of(context);
    return AsyncValueView(
      value: widget.tasks,
      data: (all) {
        bool visibleAsOpen(TodoTask t) =>
            !t.isDone || _justCompleted.contains(t.id);
        final open = all.where(visibleAsOpen).toList()
          ..sort(TaskSorting.compareIgnoringDone);
        final done = all.where((t) => !visibleAsOpen(t)).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            ...widget.header,
            TextField(
              controller: _quickAdd,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.taskQuickAdd,
                prefixIcon: const Icon(Icons.add_task),
              ),
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _openEditor(v.trim());
              },
            ),
            const SizedBox(height: 8),
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    widget.emptyText,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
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
    );
  }
}
