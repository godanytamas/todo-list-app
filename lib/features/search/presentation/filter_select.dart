import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/theme/app_font_sizes.dart';

/// Egy választható érték a szűrőben.
class FilterOption<T> {
  const FilterOption(this.value, this.label, {this.leading, this.trailing});

  final T value;
  final String label;
  final Widget? leading;
  final String? trailing;
}

/// Select stílusú szűrő a kereséshez. Desktopon és weben lenyíló menü,
/// telefonon alulról felúszó panel. [multiple] esetén egyszerre több érték
/// is választható, különben pontosan egy.
class FilterSelect<T> extends StatelessWidget {
  const FilterSelect({
    super.key,
    required this.label,
    required this.icon,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.multiple = true,
  });

  final String label;
  final IconData icon;
  final List<FilterOption<T>> options;
  final Set<T> selected;
  final ValueChanged<Set<T>> onChanged;
  final bool multiple;

  String _summary() {
    final chosen = options.where((o) => selected.contains(o.value)).toList();
    if (!multiple && chosen.isNotEmpty) return chosen.first.label;
    if (chosen.isEmpty) return label;
    if (chosen.length == 1) return chosen.first.label;
    return '$label: ${chosen.length}';
  }

  void _toggle(T value) {
    if (!multiple) {
      onChanged({value});
    } else if (selected.contains(value)) {
      onChanged({...selected}..remove(value));
    } else {
      onChanged({...selected, value});
    }
  }

  @override
  Widget build(BuildContext context) {
    // Kiemelt, ha eltér az alapértéktől (egyes választásnál az első
    // lehetőség az alap).
    final active = multiple
        ? selected.isNotEmpty
        : options.isNotEmpty && !selected.contains(options.first.value);
    if (Breakpoints.isWide(context)) {
      return MenuAnchor(
        menuChildren: [
          for (final o in options)
            multiple
                ? CheckboxMenuButton(
                    value: selected.contains(o.value),
                    closeOnActivate: false,
                    onChanged: (_) => _toggle(o.value),
                    trailingIcon: _trailing(context, o),
                    child: _optionLabel(o),
                  )
                : MenuItemButton(
                    leadingIcon: Icon(
                      Icons.check,
                      size: 18,
                      color: selected.contains(o.value)
                          ? null
                          : Colors.transparent,
                    ),
                    onPressed: () => _toggle(o.value),
                    child: _optionLabel(o),
                  ),
        ],
        builder: (context, controller, _) => _SelectButton(
          icon: icon,
          text: _summary(),
          active: active,
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      );
    }
    return _SelectButton(
      icon: icon,
      text: _summary(),
      active: active,
      onPressed: () => _openSheet(context),
    );
  }

  Widget? _trailing(BuildContext context, FilterOption<T> o) =>
      o.trailing == null
      ? null
      : Text(
          o.trailing!,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: AppFontSizes.filterOptionCount,
          ),
        );

  Widget _optionLabel(FilterOption<T> o) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (o.leading != null) ...[o.leading!, const SizedBox(width: 10)],
      Text(o.label),
    ],
  );

  Future<void> _openSheet(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      var current = {...selected};
      final l10n = context.l10n;
      return StatefulBuilder(
        builder: (context, setSheetState) {
          void pick(T value) {
            if (!multiple) {
              current = {value};
              onChanged(current);
              Navigator.pop(context);
              return;
            }
            setSheetState(() {
              current.contains(value)
                  ? current.remove(value)
                  : current.add(value);
            });
            onChanged({...current});
          }

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (multiple && current.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setSheetState(current.clear);
                            onChanged({});
                          },
                          child: Text(l10n.filterClear),
                        ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final o in options)
                        ListTile(
                          leading: o.leading,
                          title: Text(o.label),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (o.trailing != null)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Text(o.trailing!),
                                ),
                              if (multiple)
                                Checkbox(
                                  value: current.contains(o.value),
                                  onChanged: (_) => pick(o.value),
                                )
                              else
                                Icon(
                                  Icons.check,
                                  color: current.contains(o.value)
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.transparent,
                                ),
                            ],
                          ),
                          onTap: () => pick(o.value),
                        ),
                    ],
                  ),
                ),
                if (multiple)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.filterDone),
                    ),
                  ),
                SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ],
            ),
          );
        },
      );
    },
  );
}

/// A select gomb: ikon, a választás összefoglalója és lefelé nyíl.
class _SelectButton extends StatelessWidget {
  const _SelectButton({
    required this.icon,
    required this.text,
    required this.active,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // Ugyanolyan chip, mint az értesítések szűrői.
    final fg = AppTheme.chipForeground(context, active);
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: fg),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(text, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 2),
          Icon(Icons.arrow_drop_down, size: 18, color: fg),
        ],
      ),
      labelStyle: TextStyle(color: fg),
      showCheckmark: false,
      selected: active,
      onSelected: (_) => onPressed(),
    );
  }
}

/// „Szűrők törlése” a szűrők sorában: ugyanolyan magas chip, mint a
/// szűrők, így a sor nem mozdul el, amikor megjelenik. Szövegként (háttér
/// nélkül) jelenik meg, mint egy szöveges gomb.
class FilterClearChip extends StatelessWidget {
  const FilterClearChip({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ActionChip(
      label: Text(label),
      labelStyle: TextStyle(color: primary, fontWeight: FontWeight.w600),
      backgroundColor: Colors.transparent,
      side: BorderSide.none,
      onPressed: onPressed,
    );
  }
}
