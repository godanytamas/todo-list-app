import 'package:material_ui/material_ui.dart';

import '../theme/app_font_sizes.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

/// Üres lista vagy listaszakasz szövege: szürke, középre zárva (az egész
/// alkalmazásban így).
class EmptyListText extends StatelessWidget {
  const EmptyListText(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.symmetric(vertical: 24),
    this.small = false,
  });

  final String text;
  final EdgeInsetsGeometry padding;

  /// Kisebb betű (pl. a feladat adatlapján).
  final bool small;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = small ? theme.textTheme.bodySmall : theme.textTheme.bodyMedium;
    return Padding(
      padding: padding,
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: base?.copyWith(
            fontSize: small ? null : AppFontSizes.taskListEmpty,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
