import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../tasks/presentation/widgets/task_kind.dart';
import '../../application/projects_providers.dart';
import '../../domain/project.dart';
import '../../domain/project_state.dart';

/// A projekt munkafolyamat-állapotainak szerkesztése: átnevezés, új
/// állapot, törlés és a köztes állapotok sorrendje. Az első a kezdő, az
/// utolsó a kész állapot, ezek nem törölhetők.
Future<void> editProjectStates(
  BuildContext context,
  WidgetRef ref,
  Project project,
) async {
  final states = await showAdaptiveForm<List<ProjectState>>(
    context,
    builder: (_) => _StatesForm(initial: project.states),
  );
  if (states == null) return;
  unawaited(ref.read(projectsRepositoryProvider).setStates(project.id, states));
}

class _StatesForm extends StatefulWidget {
  const _StatesForm({required this.initial});

  final List<ProjectState> initial;

  @override
  State<_StatesForm> createState() => _StatesFormState();
}

class _Row {
  _Row(this.id, String name) : controller = TextEditingController(text: name);

  final String id;
  final TextEditingController controller;
}

class _StatesFormState extends State<_StatesForm> {
  late final List<_Row> _rows;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final l10n = context.l10n;
    _rows = [for (final s in widget.initial) _Row(s.id, stateLabel(s, l10n))];
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  void _add() => setState(() {
    _rows.insert(
      _rows.length - 1,
      _Row('s${DateTime.now().microsecondsSinceEpoch}', ''),
    );
  });

  void _remove(_Row r) => setState(() {
    _rows.remove(r);
    r.controller.dispose();
  });

  void _save() {
    final l10n = context.l10n;
    final result = <ProjectState>[];
    for (final (i, r) in _rows.indexed) {
      final name = r.controller.text.trim();
      // Üresen hagyott új állapot kimarad; a kezdő és kész alap nevet kap.
      if (name.isEmpty && i != 0 && i != _rows.length - 1) continue;
      final fallback = stateLabel(ProjectState(r.id, ''), l10n);
      result.add(ProjectState(r.id, name.isEmpty ? fallback : name));
    }
    Navigator.pop(context, result);
  }

  Widget _field(_Row r, int index, {Widget? leading, Widget? trailing}) =>
      Padding(
        key: ValueKey(r.id),
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            SizedBox(width: 32, child: leading),
            Expanded(
              child: TextField(
                key: Key('stateName-$index'),
                controller: r.controller,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: context.l10n.projectStateName,
                ),
              ),
            ),
            SizedBox(width: 40, child: trailing),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final middle = _rows.sublist(1, _rows.length - 1);
    return AdaptiveForm(
      title: Text(l10n.projectStates),
      content: SizedBox(
        width: AdaptiveForm.standardWidth,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.projectStatesHint,
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
              const SizedBox(height: 12),
              _field(
                _rows.first,
                0,
                leading: Icon(Icons.play_arrow_rounded, color: muted),
              ),
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) => setState(() {
                  final r = _rows.removeAt(from + 1);
                  _rows.insert(to + 1, r);
                }),
                children: [
                  for (final (i, r) in middle.indexed)
                    _field(
                      r,
                      i + 1,
                      leading: ReorderableDragStartListener(
                        index: i,
                        child: Icon(Icons.drag_indicator_rounded, color: muted),
                      ),
                      trailing: IconButton(
                        key: Key('stateRemove-${i + 1}'),
                        tooltip: l10n.commonRemove,
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => _remove(r),
                      ),
                    ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('stateAdd'),
                  onPressed: _add,
                  icon: const Icon(Icons.add),
                  label: Text(l10n.projectStateAdd),
                ),
              ),
              const SizedBox(height: 4),
              _field(
                _rows.last,
                _rows.length - 1,
                leading: Icon(Icons.check_circle_outline, color: muted),
              ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('statesSave'),
          onPressed: _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
