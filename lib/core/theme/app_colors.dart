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

  // A brand színhez illő kiegészítő színek (lágy, kártyás design).

  /// Kiemelés: aktív elem, a mai nap, a napi cél jelző.
  static const accent = Color(0xFFF77F00);

  /// Meleg sárga másodlagos kiemelés.
  static const sun = Color(0xFFFCBF49);

  /// A brand szín világos, kékes párja (kártyák, díszítő formák).
  static const sky = Color(0xFF669BBC);

  /// Krémszínű, lágy felület (díszítés a fejlécekben).
  static const cream = Color(0xFFFDF0D5);

  /// Világos mód háttere (a kártyák fehérek rajta).
  static const backgroundLight = Color(0xFFF5F6F8);

  /// Sötét mód háttere és kártyái.
  static const backgroundDark = Color(0xFF0B1620);
  static const cardDark = Color(0xFF14232F);

  /// A fejléc sötétebb díszítő foltja a brand színen.
  static const brandDeep = Color(0xFF00243A);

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
