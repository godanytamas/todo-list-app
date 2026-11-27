import 'package:material_ui/material_ui.dart';

/// Az app összes rögzített színe egy helyen. A felület többi színe a
/// [ColorScheme]-ből jön, ami a [brand] színből készül (lásd `AppTheme`).
///
/// A logó és az ikonok forrásai (`store/logo/*.svg`) és a store képek
/// (`tool/store_screenshots/compose.py`) ugyanezt a brand színt használják.
abstract final class AppColors {
  /// Brand szín (logó) és a világos téma primary színe.
  static const brand = Color(0xFF003049);

  /// Sürgős feladat jelölése (flag, szegmens, jelölőnégyzet kerete).
  static const urgent = Color(0xFFD62828);

  /// Teljesített napi cél.
  static const success = Color(0xFF22A06B);

  /// A projektekhez választható színek.
  static const projectPalette = <int>[
    0xFF003049, // brand (sötétkék)
    0xFF2E9BF0, // kék
    0xFF14B8A6, // türkiz
    0xFF22A06B, // zöld
    0xFF84CC16, // lime
    0xFFF5B400, // sárga
    0xFFF97316, // narancs
    0xFFEF4444, // piros
    0xFFEC4899, // rózsaszín
    0xFFA855F7, // lila
    0xFF8B5E3C, // barna
    0xFF64748B, // pala
  ];
}
