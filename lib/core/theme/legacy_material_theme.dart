// A flutter_quill még a régi material könyvtárat használja.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fm;
import 'package:material_ui/material_ui.dart';

/// Téma a `package:flutter/material.dart`-ra épülő csomagoknak (pl. a
/// flutter_quill jegyzet eszköztára). Ezek nem látják az app
/// `material_ui` témáját, ezért nélküle az alap lila színeket használnák.
abstract final class LegacyMaterialTheme {
  static fm.ThemeData from(ThemeData theme) {
    final s = theme.colorScheme;
    final scheme = fm.ColorScheme(
      brightness: s.brightness,
      primary: s.primary,
      onPrimary: s.onPrimary,
      primaryContainer: s.primaryContainer,
      onPrimaryContainer: s.onPrimaryContainer,
      secondary: s.secondary,
      onSecondary: s.onSecondary,
      secondaryContainer: s.secondaryContainer,
      onSecondaryContainer: s.onSecondaryContainer,
      tertiary: s.tertiary,
      onTertiary: s.onTertiary,
      tertiaryContainer: s.tertiaryContainer,
      onTertiaryContainer: s.onTertiaryContainer,
      error: s.error,
      onError: s.onError,
      errorContainer: s.errorContainer,
      onErrorContainer: s.onErrorContainer,
      surface: s.surface,
      onSurface: s.onSurface,
      onSurfaceVariant: s.onSurfaceVariant,
      surfaceContainerLowest: s.surfaceContainerLowest,
      surfaceContainerLow: s.surfaceContainerLow,
      surfaceContainer: s.surfaceContainer,
      surfaceContainerHigh: s.surfaceContainerHigh,
      surfaceContainerHighest: s.surfaceContainerHighest,
      outline: s.outline,
      outlineVariant: s.outlineVariant,
      shadow: s.shadow,
      scrim: s.scrim,
      inverseSurface: s.inverseSurface,
      onInverseSurface: s.onInverseSurface,
      inversePrimary: s.inversePrimary,
      surfaceTint: s.surfaceTint,
    );
    return fm.ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: fm.VisualDensity.standard,
      fontFamily: theme.textTheme.bodyMedium?.fontFamily,
    );
  }
}
