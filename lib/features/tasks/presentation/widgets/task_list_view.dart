import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/async_value_view.dart';
import '../../../../core/widgets/page_width.dart';
import '../../application/task_sorting.dart';
import '../../domain/todo_task.dart';
import 'completed_section.dart';
import 'quick_add_field.dart';
import 'task_tile.dart';
import '../../../../core/theme/app_font_sizes.dart';

/// Feladatlista gyors hozzáadással, nyitott feladatokkal és alul a
/// lenyitható „Lezárt feladatok” szekcióval. A projektben és a gyors
/// listán is ezt használjuk.
///
/// Az itt kipipált feladatok áthúzva a helyükön maradnak, és csak a
/// képernyő elhagyása után kerülnek a lezártak közé.
class TaskListView extends ConsumerStatefulWidget {
  const TaskListView({
    super.key,
    required this.tasks,
    required this.projectId,
    required this.emptyText,
    this.header = const [],
    this.showQuickAdd = true,
    this.showState = false,
    this.showCompleted = true,
  });

  /// A lezárt feladatok lenyitható szakasza a lista alján. A projekt
  /// feladatainál nincs: ott külön „Nemrég lezárt” fül van.
  final bool showCompleted;

  /// Gyors hozzáadás mező a lista tetején (projektben nincs, ott a „+”).
  final bool showQuickAdd;

  /// A feladatok munkafolyamat-állapota a soron (projekt listanézet).
  final bool showState;

  final AsyncValue<List<TodoTask>> tasks;

  /// Ide kerülnek az új feladatok (üres = projekt nélkül).
  final String projectId;
  final String emptyText;

  /// A lista fölé kerülő elemek (pl. jegyzetek).
  final List<Widget> header;

  @override
  ConsumerState<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends ConsumerState<TaskListView> {
  final _justCompleted = <String>{};

  void _onDoneChanged(TodoTask task, bool done) {
    setState(() {
      if (done) {
        _justCompleted.add(task.id);
      } else {
        _justCompleted.remove(task.id);
      }
    });
  }

  // Csak a listaelemek kapják a közös tartalomszélességet (mint az
  // Összegzés), a fejléc, a gyors hozzáadás és a többi teljes szélességű.
  Widget _tile(TodoTask t) => ContentWidth(
    key: ValueKey(t.id),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TaskTile(
        task: t,
        onDoneChanged: _onDoneChanged,
        showState: widget.showState,
      ),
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
            if (widget.showQuickAdd) ...[
              QuickAddField(projectId: widget.projectId),
              const SizedBox(height: 8),
            ],
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    widget.emptyText,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: AppFontSizes.taskListEmpty,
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
            if (widget.showCompleted) ...[
              const SizedBox(height: 8),
              CompletedSection(
                count: done.length,
                children: [for (final t in done) _tile(t)],
              ),
            ],
          ],
        );
      },
    );
  }
}
