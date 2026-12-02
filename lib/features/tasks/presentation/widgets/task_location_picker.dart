import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/adaptive_dropdown.dart';
import '../../../projects/application/projects_providers.dart';

/// A feladat helyének kiválasztása: projekt nélkül (gyors lista) vagy egy
/// projekt. Az érték a projekt azonosítója (üres: gyors lista).
class TaskLocationPicker extends ConsumerWidget {
  const TaskLocationPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final projects = (ref.watch(projectsProvider).value ?? const [])
        .where((p) => !p.archived || p.id == value)
        .toList();

    Widget quick() => Row(
      children: [
        const Icon(Icons.bolt_rounded, size: 20),
        const SizedBox(width: 10),
        Flexible(
          child: Text(l10n.taskLocationQuick, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem(value: '', child: quick()),
      for (final p in projects)
        DropdownMenuItem(
          value: p.id,
          child: Row(
            children: [
              Icon(Icons.circle, size: 12, color: Color(p.colorValue)),
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  p.name,
                  key: Key('location-${p.id}'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
    ];
    final known = items.any((i) => i.value == value);
    return AdaptiveDropdown<String>(
      value: known ? value : '',
      sheetTitle: l10n.taskLocation,
      style: AppTheme.taskFieldStyle(context),
      items: items,
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
