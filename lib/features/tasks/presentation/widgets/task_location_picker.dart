import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/adaptive_dropdown.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../projects/application/folder_lock_providers.dart';
import '../../../projects/application/projects_providers.dart';

/// Egy feladat helye: projekt nélkül (gyors lista), közvetlenül egy
/// projektben, vagy egy projekt mappájában. Ha a [newFolder] meg van adva,
/// mentéskor ilyen nevű új mappa jön létre a projektben, és abba kerül a
/// feladat.
typedef TaskLocation = ({String projectId, String listId, String? newFolder});

/// A feladat helyének kiválasztása. Minden projekt alatt utolsó elemként
/// „Új mappa…” is választható.
class TaskLocationPicker extends ConsumerStatefulWidget {
  const TaskLocationPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TaskLocation value;
  final ValueChanged<TaskLocation> onChanged;

  @override
  ConsumerState<TaskLocationPicker> createState() => _TaskLocationPickerState();
}

class _TaskLocationPickerState extends ConsumerState<TaskLocationPicker> {
  static const _newMarker = '+new';
  static const _pendingMarker = '+pending';

  /// A lenyíló menü állapota: az „Új mappa…” után ezzel állítjuk be a
  /// megjelenített értéket (megszakításkor vissza az előzőre).
  final _field = GlobalKey<FormFieldState<String>>();

  void _syncField() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _field.currentState?.didChange(_key(widget.value));
  });

  static String _key(TaskLocation l) => l.newFolder != null
      ? '${l.projectId}/$_pendingMarker'
      : '${l.projectId}/${l.listId}';

  Future<void> _askNewFolder(String projectId) async {
    final l10n = context.l10n;
    final name = await showTextInputDialog(
      context,
      title: l10n.listNew,
      hint: l10n.listNameHint,
      confirmLabel: l10n.commonOk,
    );
    if (!mounted) return;
    if (name != null) {
      widget.onChanged((projectId: projectId, listId: '', newFolder: name));
    }
    _syncField();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final l10n = context.l10n;
    final projects = (ref.watch(projectsProvider).value ?? const [])
        .where((p) => !p.archived || p.id == value.projectId)
        .toList();
    final lists = (ref.watch(allListsByIdProvider).value ?? const {}).values
        .toList();
    final locked = ref.watch(lockedListIdsProvider);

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
        // Zárolt (nem feloldott) mappába nem lehet áthelyezni.
        for (final l in lists.where(
          (l) =>
              l.projectId == p.id &&
              ((!locked.contains(l.id) && !l.archived) || l.id == value.listId),
        ))
          _folderItem('${p.id}/${l.id}', l.name, Color(p.colorValue)),
        if (value.newFolder != null && value.projectId == p.id)
          _folderItem(
            '${p.id}/$_pendingMarker',
            l10n.taskLocationNewFolderNamed(value.newFolder!),
            Color(p.colorValue),
          ),
        if (!p.archived)
          DropdownMenuItem(
            value: '${p.id}/$_newMarker',
            child: Padding(
              padding: const EdgeInsets.only(left: 24),
              child: Row(
                children: [
                  Icon(
                    Icons.create_new_folder_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      l10n.taskLocationNewFolder,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ];

    // A kiválasztott hely teljes útvonalként: „Projekt / mappa”.
    final projectById = {for (final p in projects) p.id: p};
    final listById = {for (final l in lists) l.id: l};
    Widget selectedPath(String key) {
      final parts = key.split('/');
      final p = projectById[parts[0]];
      if (p == null) {
        return Row(
          children: [
            const Icon(Icons.bolt_rounded, size: 20),
            const SizedBox(width: 10),
            Text(l10n.taskLocationQuick),
          ],
        );
      }
      final folder = switch (parts[1]) {
        '' || _newMarker => null,
        _pendingMarker => l10n.taskLocationNewFolderNamed(value.newFolder!),
        final id => listById[id]?.name,
      };
      return Row(
        children: [
          Icon(
            folder == null ? Icons.circle : Icons.folder_rounded,
            size: folder == null ? 12 : 18,
            color: Color(p.colorValue),
          ),
          SizedBox(width: folder == null ? 14 : 10),
          Flexible(
            child: Text(
              folder == null ? p.name : '${p.name} / $folder',
              key: const Key('locationPath'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }

    final current = _key(value);
    final known = items.any((i) => i.value == current);
    return AdaptiveDropdown<String>(
      fieldKey: _field,
      value: known ? current : '/',
      sheetTitle: l10n.taskLocation,
      items: items,
      selectedItemBuilder: (_) => [
        for (final i in items) selectedPath(i.value!),
      ],
      onChanged: (v) {
        if (v == null) return;
        final parts = v.split('/');
        switch (parts[1]) {
          case _newMarker:
            _askNewFolder(parts[0]);
          case _pendingMarker:
            break;
          default:
            widget.onChanged((
              projectId: parts[0],
              listId: parts[1],
              newFolder: null,
            ));
        }
      },
    );
  }

  DropdownMenuItem<String> _folderItem(String key, String name, Color color) =>
      DropdownMenuItem(
        value: key,
        child: Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Row(
            children: [
              Icon(Icons.folder_rounded, size: 18, color: color),
              const SizedBox(width: 10),
              Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      );
}
