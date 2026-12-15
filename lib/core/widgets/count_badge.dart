import 'package:material_ui/material_ui.dart';

import '../theme/app_font_sizes.dart';
import '../theme/app_theme.dart';

/// Darabszám jelvény (szekciók fejléce, oldalmenü projektjei).
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, this.color});

  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = color ?? scheme.onSurfaceVariant;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color == null
            ? scheme.surfaceContainerHigh
            : fg.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: fg,
          fontFamily: AppTheme.monoFamily,
          fontWeight: FontWeight.w500,
          fontSize: AppFontSizes.countBadgeMono,
        ),
      ),
    );
  }
}
