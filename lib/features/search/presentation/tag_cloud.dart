import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_font_sizes.dart';

/// Címkék „felhőként”, egységes betűmérettel (a gyakoriság nem számít).
class TagCloud extends StatelessWidget {
  const TagCloud({
    super.key,
    required this.tags,
    required this.onTap,
    this.selected,
    this.showCounts = false,
    this.dense = false,
  });

  final List<({String tag, int count})> tags;
  final ValueChanged<String> onTap;
  final String? selected;
  final bool showCounts;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fontSize = dense ? AppFontSizes.tagCloudDense : AppFontSizes.tagCloud;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final t in tags)
          Material(
            color: t.tag == selected
                ? scheme.secondaryContainer
                : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              key: ValueKey('tag-${t.tag}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => onTap(t.tag),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dense ? 8 : 10,
                  vertical: dense ? 4 : 6,
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '#${t.tag}'),
                      if (showCounts)
                        TextSpan(
                          text: '  ${t.count}',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
