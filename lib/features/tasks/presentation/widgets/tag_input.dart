import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../domain/tag.dart';
import '../../../../core/theme/app_font_sizes.dart';

/// Címkék megadása: a hozzáadott címkék egy sorban, mellettük a
/// hozzáadás is egy címke formájú elem.
///
/// Széles képernyőn a hozzáadásra kattintva helyben szerkeszthető, és
/// alatta megjelennek a már meglévő címkék, gépelés közben szűkülve. Ha a
/// beírt címke még nincs a listában, Enterre újként kerül fel. Telefonon
/// ugyanez alulról felúszó lapon történik.
class TagInput extends StatefulWidget {
  const TagInput({
    super.key,
    required this.selected,
    required this.saved,
    required this.onChanged,
  });

  final List<String> selected;
  final List<String> saved;
  final ValueChanged<List<String>> onChanged;

  @override
  State<TagInput> createState() => _TagInputState();
}

/// A címke hozzáadása a listához: üres, „/” jelet tartalmazó vagy már
/// meglévő címkét nem ad hozzá. Ha a mentett címkék között van ilyen, annak
/// írásmódját használja.
List<String>? _withTag(List<String> selected, List<String> saved, String name) {
  final value = name.trim();
  if (value.isEmpty || value.contains('/')) return null;
  final key = Tag.keyOf(value);
  if (selected.any((t) => Tag.keyOf(t) == key)) return null;
  final existing = saved.where((t) => Tag.keyOf(t) == key).firstOrNull;
  return [...selected, existing ?? value];
}

/// A mentett címkék közül a még nem hozzáadottak, a [query]-re szűrve.
List<String> _options(List<String> selected, List<String> saved, String text) {
  final query = Tag.keyOf(text.trim());
  final taken = selected.map(Tag.keyOf).toSet();
  return saved
      .where((t) => !taken.contains(Tag.keyOf(t)))
      .where((t) => query.isEmpty || Tag.keyOf(t).contains(query))
      .toList();
}

class _TagInputState extends State<TagInput> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) {
        _controller.clear();
        setState(() => _editing = false);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(String name) {
    final next = _withTag(widget.selected, widget.saved, name);
    if (next != null) widget.onChanged(next);
    _controller.clear();
  }

  void _remove(String name) =>
      widget.onChanged(widget.selected.where((t) => t != name).toList());

  void _startEditing() {
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = Breakpoints.isWide(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final t in widget.selected)
          InputChip(
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            key: ValueKey('selectedTag-$t'),
            label: Text(t),
            avatar: const Icon(Icons.sell_outlined, size: 16),
            onDeleted: () => _remove(t),
          ),
        if (wide && _editing)
          _InlineTagField(
            controller: _controller,
            focusNode: _focus,
            optionsFor: (text) => _options(widget.selected, widget.saved, text),
            onAdd: _add,
          )
        else
          ActionChip(
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            key: const Key('tagAddChip'),
            avatar: const Icon(Icons.add, size: 16),
            label: Text(context.l10n.taskTagAdd),
            onPressed: wide
                ? _startEditing
                : () => unawaited(
                    showTagPickerSheet(
                      context,
                      selected: widget.selected,
                      saved: widget.saved,
                      onChanged: widget.onChanged,
                    ),
                  ),
          ),
      ],
    );
  }
}

/// Címke formájú, helyben szerkeszthető mező a meglévő címkék lenyíló
/// listájával.
class _InlineTagField extends StatefulWidget {
  const _InlineTagField({
    required this.controller,
    required this.focusNode,
    required this.optionsFor,
    required this.onAdd,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> Function(String text) optionsFor;
  final ValueChanged<String> onAdd;

  @override
  State<_InlineTagField> createState() => _InlineTagFieldState();
}

class _InlineTagFieldState extends State<_InlineTagField> {
  final _link = LayerLink();
  final _overlay = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    widget.focusNode.addListener(_syncOverlay);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncOverlay());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    widget.focusNode.removeListener(_syncOverlay);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _syncOverlay() {
    if (!mounted) return;
    widget.focusNode.hasFocus ? _overlay.show() : _overlay.hide();
  }

  void _add(String name) {
    widget.onAdd(name);
    widget.focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppTheme.controlRadius);
    return OverlayPortal(
      controller: _overlay,
      overlayChildBuilder: (context) {
        final options = widget.optionsFor(widget.controller.text);
        if (options.isEmpty) return const SizedBox.shrink();
        return Align(
          alignment: AlignmentDirectional.topStart,
          child: CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomLeft,
            offset: const Offset(0, 4),
            // A listára kattintás ne vegye el a fókuszt a mezőtől.
            child: TextFieldTapRegion(
              child: Material(
                elevation: 4,
                borderRadius: radius,
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxHeight: 240,
                    maxWidth: 240,
                    minWidth: 200,
                  ),
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: [
                      for (final t in options)
                        ListTile(
                          key: ValueKey('tagSuggestion-$t'),
                          dense: true,
                          leading: const Icon(Icons.sell_outlined, size: 18),
                          title: Text(t),
                          onTap: () => _add(t),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: CompositedTransformTarget(
        link: _link,
        child: SizedBox(
          width: 200,
          child: TextField(
            key: const Key('tagField'),
            controller: widget.controller,
            focusNode: widget.focusNode,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: AppFontSizes.taskTagInput),
            decoration: InputDecoration(
              isDense: true,
              hintText: context.l10n.taskTagAdd,
              prefixIcon: const Icon(Icons.sell_outlined, size: 16),
              prefixIconConstraints: const BoxConstraints(minWidth: 32),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              border: OutlineInputBorder(borderRadius: radius),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            // Enter: a beírt címke kerül fel (ha még nincs, újként), és a
            // mező szerkeszthető marad a következőhöz.
            onEditingComplete: () {},
            onSubmitted: _add,
          ),
        ),
      ),
    );
  }
}

/// Telefonon: alulról felúszó lap a címkék hozzáadásához. A mező alatt a
/// meglévő címkék listája gépelés közben szűkül; Enterre a beírt címke
/// újként kerül fel. Minden változás azonnal az [onChanged]-be megy.
Future<void> showTagPickerSheet(
  BuildContext context, {
  required List<String> selected,
  required List<String> saved,
  required ValueChanged<List<String>> onChanged,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) =>
      _TagPickerSheet(selected: selected, saved: saved, onChanged: onChanged),
);

class _TagPickerSheet extends StatefulWidget {
  const _TagPickerSheet({
    required this.selected,
    required this.saved,
    required this.onChanged,
  });

  final List<String> selected;
  final List<String> saved;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_TagPickerSheet> createState() => _TagPickerSheetState();
}

class _TagPickerSheetState extends State<_TagPickerSheet> {
  final _controller = TextEditingController();
  late var _current = [...widget.selected];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update(List<String>? next) {
    _controller.clear();
    setState(() {
      if (next == null) return;
      _current = next;
      widget.onChanged(next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = _options(_current, widget.saved, _controller.text);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.taskTags,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontSize: AppFontSizes.taskTagSheetTitle),
                    ),
                  ),
                  TextButton(
                    key: const Key('tagSheetDone'),
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.commonOk),
                  ),
                ],
              ),
            ),
            if (_current.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in _current)
                      InputChip(
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        label: Text(t),
                        avatar: const Icon(Icons.sell_outlined, size: 16),
                        onDeleted: () =>
                            _update(_current.where((x) => x != t).toList()),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: TextField(
                key: const Key('tagSheetField'),
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: l10n.taskTagAdd,
                  prefixIcon: const Icon(Icons.sell_outlined),
                ),
                onChanged: (_) => setState(() {}),
                // Enter után a mező nyitva marad a következő címkéhez.
                onEditingComplete: () {},
                onSubmitted: (v) =>
                    _update(_withTag(_current, widget.saved, v)),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final t in options)
                    ListTile(
                      key: ValueKey('tagSuggestion-$t'),
                      leading: const Icon(Icons.sell_outlined),
                      title: Text(t),
                      onTap: () => _update(_withTag(_current, widget.saved, t)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
