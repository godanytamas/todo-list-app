import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'breakpoints.dart';

/// Lenyíló választó: széles képernyőn hagyományos lenyíló menü, telefonon
/// a mezőre koppintva alulról felúszó lapon jelennek meg a lehetőségek.
class AdaptiveDropdown<T> extends StatelessWidget {
  const AdaptiveDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.fieldKey,
    this.selectedItemBuilder,
    this.decoration = const InputDecoration(),
    this.sheetTitle,
    this.style,
  });

  /// A kiválasztott érték betűstílusa a mezőben.
  final TextStyle? style;

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  /// A széles nézet lenyíló mezőjének kulcsa (pl. az állapota eléréséhez).
  final Key? fieldKey;
  final DropdownButtonBuilder? selectedItemBuilder;
  final InputDecoration decoration;

  /// A felúszó lap címe.
  final String? sheetTitle;

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isWide(context)) {
      return DropdownButtonFormField<T>(
        key: fieldKey,
        initialValue: value,
        isExpanded: true,
        decoration: decoration,
        items: items,
        selectedItemBuilder: selectedItemBuilder,
        style: style,
        onChanged: onChanged,
      );
    }
    final index = items.indexWhere((i) => i.value == value);
    final Widget? shown = index < 0
        ? null
        : selectedItemBuilder?.call(context)[index] ?? items[index].child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => unawaited(_openSheet(context)),
      child: InputDecorator(
        decoration: decoration.copyWith(
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        isEmpty: shown == null,
        child: shown == null
            ? const SizedBox.shrink()
            : DefaultTextStyle.merge(style: style, child: shown),
      ),
    );
  }

  Future<void> _openSheet(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            if (sheetTitle != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Text(
                  sheetTitle!,
                  style: Theme.of(sheet).textTheme.titleMedium,
                ),
              ),
            for (final (i, item) in items.indexed)
              ListTile(
                key: ValueKey('sheetOption-$i'),
                title: item.child,
                selected: item.value == value,
                selectedColor: scheme.onSurface,
                trailing: item.value == value
                    ? Icon(Icons.check_rounded, color: scheme.primary)
                    : null,
                onTap: () {
                  Navigator.pop(sheet);
                  onChanged(item.value);
                },
              ),
          ],
        ),
      ),
    );
  }
}
