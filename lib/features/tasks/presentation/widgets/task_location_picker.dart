import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../projects/application/projects_providers.dart';

/// Egy feladat helye: projekt nélkül (gyors lista), közvetlenül egy
/// projektben, vagy egy projekt mappájában.
typedef TaskLocation = ({String projectId, String listId});

class TaskLocationPicker extends ConsumerWidget {
  const TaskLocationPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TaskLocation value;
  final ValueChanged<TaskLocation> onChanged;

  static String _key(TaskLocation l) => '${l.projectId}/${l.listId}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final projects = (ref.watch(projectsProvider).value ?? const [])
        .where((p) => !p.archived || p.id == value.projectId)
        .toList();
    final lists = (ref.watch(allListsByIdProvider).value ?? const {}).values
        .toList();

    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: '/',
        child: Row(
          children: [
            const Icon(Icons.bolt_rounded, size: 20),
            const SizedBox(width: 10),
            Text(l10n.taskLocationQuick),
          ],
        ),
      ),
      for (final p in projects) ...[
        DropdownMenuItem(
          value: '${p.id}/',
          child: Row(
            children: [
              Icon(Icons.circle, size: 12, color: Color(p.colorValue)),
              const SizedBox(width: 14),
              Flexible(child: Text(p.name, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
        for (final l in lists.where((l) => l.projectId == p.id))
          DropdownMenuItem(
            value: '${p.id}/${l.id}',
            child: Padding(
              padding: const EdgeInsets.only(left: 24),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_rounded,
                    size: 18,
                    color: Color(p.colorValue),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(l.name, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
      ],
    ];

    final current = _key(value);
    final known = items.any((i) => i.value == current);
    return DropdownButtonFormField<String>(
      initialValue: known ? current : '/',
      isExpanded: true,
      items: items,
      onChanged: (v) {
        if (v == null) return;
        final parts = v.split('/');
        onChanged((projectId: parts[0], listId: parts[1]));
      },
    );
  }
}
