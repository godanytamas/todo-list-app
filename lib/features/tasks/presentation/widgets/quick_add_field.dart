import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../application/tasks_providers.dart';
import '../../domain/todo_task.dart';

/// Gyors feladatfelvétel: Enterre a feladat azonnal a listába kerül (a
/// szerkesztő megnyitása nélkül), a mező fókuszban marad a következőhöz.
class QuickAddField extends ConsumerStatefulWidget {
  const QuickAddField({
    super.key,
    required this.projectId,
    required this.listId,
  });

  /// Ide kerül az új feladat (üres = projekt nélkül / mappa nélkül).
  final String projectId;
  final String listId;

  @override
  ConsumerState<QuickAddField> createState() => _QuickAddFieldState();
}

class _QuickAddFieldState extends ConsumerState<QuickAddField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final title = value.trim();
    if (title.isEmpty) return;
    final repo = ref.read(tasksRepositoryProvider);
    unawaited(
      repo.save(
        TodoTask(
          id: repo.newId(),
          projectId: widget.projectId,
          listId: widget.listId,
          title: title,
        ),
        isNew: true,
      ),
    );
    _controller.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    focusNode: _focus,
    style: Theme.of(context).textTheme.bodyMedium,
    textCapitalization: TextCapitalization.sentences,
    textInputAction: TextInputAction.done,
    decoration: InputDecoration(
      hintText: context.l10n.taskQuickAdd,
      prefixIcon: const Icon(Icons.add_task),
    ),
    onSubmitted: _submit,
  );
}
