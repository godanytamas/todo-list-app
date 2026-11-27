import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/tag.dart';

/// Címkék megadása: csak a hozzáadott címkék látszanak; gépelés közben a
/// korábban elmentett, egyező címkéket ajánlja fel.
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

class _TagInputState extends State<TagInput> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Set<String> get _selectedKeys => widget.selected.map(Tag.keyOf).toSet();

  void _add(String name) {
    final value = name.trim();
    if (value.isEmpty || value.contains('/')) return;
    if (_selectedKeys.contains(Tag.keyOf(value))) {
      _controller.clear();
      return;
    }
    widget.onChanged([...widget.selected, value]);
    _controller.clear();
  }

  void _remove(String name) =>
      widget.onChanged(widget.selected.where((t) => t != name).toList());

  @override
  Widget build(BuildContext context) {
    final query = Tag.keyOf(_controller.text);
    final suggestions = query.isEmpty
        ? const <String>[]
        : widget.saved
              .where((t) => !_selectedKeys.contains(Tag.keyOf(t)))
              .where((t) => Tag.keyOf(t).contains(query))
              .take(8)
              .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.selected.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in widget.selected)
                InputChip(
                  label: Text(t),
                  avatar: const Icon(Icons.sell_outlined, size: 16),
                  onDeleted: () => _remove(t),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            hintText: context.l10n.taskTagAdd,
            prefixIcon: const Icon(Icons.sell_outlined),
            suffixIcon: _controller.text.trim().isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => _add(_controller.text),
                  ),
          ),
          onSubmitted: _add,
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in suggestions)
                ActionChip(
                  key: ValueKey('tagSuggestion-$t'),
                  label: Text(t),
                  avatar: const Icon(Icons.add, size: 16),
                  onPressed: () => _add(t),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
