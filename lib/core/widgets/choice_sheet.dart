import 'package:material_ui/material_ui.dart';

/// Egy választási lehetőség a [showChoiceSheet]-ben.
typedef Choice<T> = ({T value, String label, IconData? icon, Key? key});

/// Telefonon a lenyíló menük helyett: alulról felúszó lap a lehetőségekkel.
/// A kiválasztott értéket adja vissza (bezáráskor nullt).
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required List<Choice<T>> choices,
  String? title,
  T? selected,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(title, style: Theme.of(sheet).textTheme.titleMedium),
            ),
          for (final c in choices)
            ListTile(
              key: c.key,
              leading: c.icon == null ? null : Icon(c.icon),
              title: Text(c.label),
              selected: c.value == selected,
              selectedColor: scheme.onSurface,
              trailing: c.value == selected
                  ? Icon(Icons.check_rounded, color: scheme.primary)
                  : null,
              onTap: () => Navigator.pop(sheet, c.value),
            ),
        ],
      ),
    ),
  );
}
