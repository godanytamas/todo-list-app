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

  // Szinkron állapotsáv (offline mód, szinkronizálás, ütközés).

  /// Offline mód: a brand szín sötét párja, fehér szöveggel.
  static const syncOffline = brandDeep;

  /// Visszatérés után a függő változások küldése.
  static const syncSyncing = sky;

  /// Minden változás felért a szerverre.
  static const syncDone = success;

  /// Ütköző módosítás a megosztott adatokban.
  static const syncConflict = accent;

  /// Jegyzet fejléce: szinkronban (pipa korongban).
  static const syncOk = success;

  /// A pipa korongja körüli áttetsző gyűrű (sötét témában is áttetsző).
  static const syncOkHalo = Color(0x4D22A06B);

  /// Jegyzet fejléce: nincs szinkronban (x korongban).
  static const syncNotSynced = urgent;

  /// Az x korongja körüli áttetsző gyűrű.
  static const syncNotSyncedHalo = Color(0x4DD62828);

  /// Jegyzet fejléce: a változás éppen megy fel (forgó jelző).
  static const syncBusy = sky;
  static const syncBusyHalo = Color(0x4D669BBC);

  /// Szöveg a sötét (offline, kész) sávon.
  static const onSyncDark = Color(0xFFFFFFFF);

  /// Szöveg a világos (szinkronizálás, ütközés) sávon.
  static const onSyncLight = brandDeep;

  // Release-ek állapota (release nézet, roadmap).

  /// Tervezett release (semleges szürke).
  static const releasePlanned = Color(0xFF7A8794);

  /// Folyamatban lévő release.
  static const releaseInProgress = accent;

  /// Kiadásra kész release (zöld).
  static const releaseReady = success;

  /// Kiadott release (kék, hogy elváljon a zöld „kiadásra kész”-től; sötét
  /// témában is jól látszik).
  static const releaseReleased = sky;

  /// Lejárt, de még nem kiadott release (piros jelzés).
  static const releaseOverdue = urgent;

  /// A roadmap „ma” vonala.
  static const roadmapToday = accent;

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

  /// A közös szerkesztésben a többi szerkesztő kurzorának és jelvényének
  /// színei (a felhasználó azonosítójából választva).
  static const collaboratorPalette = <int>[
    0xFFE76F51, // korall
    0xFF2A9D8F, // türkiz
    0xFF8E5BD8, // lila
    0xFFE9A23B, // borostyán
    0xFF3A86FF, // kék
    0xFFD6336C, // málna
    0xFF5C9E31, // zöld
    0xFF6D6875, // szürkéslila
  ];

  static Color collaborator(String uid) {
    var h = 0;
    for (final c in uid.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return Color(collaboratorPalette[h % collaboratorPalette.length]);
  }

  // Tömör stílus (gombok, kártyák), a referencia API-kliens felülethez.

  /// Szöveg a világoskék (sötét témás) gombon.
  static const onSkyButton = Color(0xFF06233A);

  /// Sötét téma: lapos, keretes kártya háttere.
  static const cardDarkFlat = Color(0xFF0F1D29);

  /// Sötét téma: felület (surfaceContainer).
  static const surfaceDarkContainer = Color(0xFF13222E);

  /// Sötét téma: kiemeltebb felület (jelvények, címkék).
  static const surfaceDarkHigh = Color(0xFF1A2D3C);

  /// Sötét téma: legkiemeltebb felület.
  static const surfaceDarkHighest = Color(0xFF203546);

  /// Sötét téma: kijelölt menüpont háttere.
  static const navSelectedDark = Color(0xFF1C3143);

  /// Sötét téma: kiválasztott chip / szegmens háttere.
  static const chipSelectedDark = Color(0xFF1C3347);

  /// Szöveg a narancs gombon.
  static const onAccent = Color(0xFF1F1100);

  /// Sötét téma: halvány vonal.
  static const outlineVariantDark = Color(0xFF1F3242);

  /// Sötét téma: kártya, mező, ablak kerete.
  static const borderDark = Color(0xFF223747);

  /// Sötét téma: keretes gomb kerete.
  static const outlinedButtonBorderDark = Color(0xFF2E475A);

  /// Sötét téma: jelölőnégyzet kerete.
  static const outlineDark = Color(0xFF4A6175);

  /// Világoskék: sötét témában a Mentés gomb, szöveges gomb, kiválasztott chip.
  static const skyLight = Color(0xFF8EC1E4);

  /// Sötét téma: másodlagos szöveg.
  static const textMutedDark = Color(0xFF93A6B8);

  /// Feladattípus kód: KÉRDÉS.
  static const taskTypeQuestion = Color(0xFF9B6BFF);

  /// Világos téma: keretes gomb kerete.
  static const outlinedButtonBorderLight = Color(0xFFCBD3DC);

  /// Világos téma: kártya, mező, ablak kerete.
  static const borderLight = Color(0xFFDDE3E9);

  /// Világos téma: kiválasztott chip / szegmens háttere.
  static const chipSelectedLight = Color(0xFFE3ECF3);

  /// Feladattípus kód: HIBA.
  static const taskTypeBug = Color(0xFFE5484D);

  /// Sötét téma: fő szöveg.
  static const textDark = Color(0xFFE6EDF3);

  /// Világos téma: kijelölt menüpont háttere.
  static const navSelectedLight = Color(0xFFE6EDF3);
}
