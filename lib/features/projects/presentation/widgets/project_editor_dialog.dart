import 'package:material_ui/material_ui.dart';

import '../../domain/project.dart';
import 'project_appearance.dart';

/// A projekt szerkesztő eredménye.
typedef ProjectDraft = ({String name, int colorValue, String iconKey});

/// Új projekt létrehozása vagy meglévő szerkesztése (név, szín, ikon).
Future<ProjectDraft?> showProjectEditor(
  BuildContext context, {
  Project? initial,
}) =>
    showDialog<ProjectDraft>(
      context: context,
      builder: (_) => _ProjectEditorDialog(initial: initial),
    );

class _ProjectEditorDialog extends StatefulWidget {
  const _ProjectEditorDialog({this.initial});

  final Project? initial;

  @override
  State<_ProjectEditorDialog> createState() => _ProjectEditorDialogState();
}

class _ProjectEditorDialogState extends State<_ProjectEditorDialog> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late int _color = widget.initial?.colorValue ?? ProjectAppearance.colors.first;
  late String _icon = widget.initial?.iconKey ?? 'folder';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop<ProjectDraft>(
      context,
      (name: name, colorValue: _color, iconKey: _icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.initial == null ? 'Új projekt' : 'Projekt szerkesztése'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProjectAvatar(colorValue: _color, iconKey: _icon, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(hintText: 'Projekt neve'),
                      onSubmitted: (_) => _save(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Szín', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in ProjectAppearance.colors)
                    _ColorDot(
                      color: Color(c),
                      selected: c == _color,
                      onTap: () => setState(() => _color = c),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Ikon', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in ProjectAppearance.icons.entries)
                    IconButton(
                      tooltip: e.key,
                      isSelected: e.key == _icon,
                      style: IconButton.styleFrom(
                        backgroundColor: e.key == _icon
                            ? Color(_color).withValues(alpha: 0.16)
                            : null,
                      ),
                      color: e.key == _icon
                          ? Color(_color)
                          : theme.colorScheme.onSurfaceVariant,
                      icon: Icon(e.value),
                      onPressed: () => setState(() => _icon = e.key),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Mégse'),
        ),
        FilledButton(onPressed: _save, child: const Text('Mentés')),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: selected
              ? const Icon(Icons.check, size: 18, color: Colors.white)
              : null,
        ),
      );
}
