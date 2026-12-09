import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_font_sizes.dart';

/// „Lezárt feladatok” szekció a lista alján: alapból csukva, lenyitható.
class CompletedSection extends StatefulWidget {
  const CompletedSection({
    super.key,
    required this.count,
    required this.children,
  });

  final int count;
  final List<Widget> children;

  @override
  State<CompletedSection> createState() => _CompletedSectionState();
}

class _CompletedSectionState extends State<CompletedSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.count > 0;
    final color = enabled
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.outline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        InkWell(
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          onTap: enabled ? () => setState(() => _expanded = !_expanded) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Row(
              children: [
                AnimatedRotation(
                  turns: _expanded && enabled ? 0.25 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(Icons.chevron_right, color: color),
                ),
                const SizedBox(width: 6),
                Icon(Icons.task_alt, size: 18, color: color),
                const SizedBox(width: 8),
                Text(
                  context.l10n.listCompletedSection(widget.count),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: AppFontSizes.taskListCompletedHeader,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_expanded && enabled) ...widget.children,
      ],
    );
  }
}
