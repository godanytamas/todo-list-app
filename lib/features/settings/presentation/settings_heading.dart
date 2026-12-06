import 'package:material_ui/material_ui.dart';

/// Szakaszcím a beállítások oldalain (pl. Megjelenés, Alkalmazás): mindenhol
/// ugyanaz a betűtípus és szín.
class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key});

  final String text;

  /// A szakaszcímek betűstílusa (máshol is, pl. a projekt beállításaiban).
  static TextStyle? styleOf(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.titleSmall?.copyWith(
      color: theme.colorScheme.primary,
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
    child: Text(text, style: styleOf(context)),
  );
}
