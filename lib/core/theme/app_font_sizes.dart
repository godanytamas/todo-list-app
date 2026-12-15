/// Az app összes rögzített betűmérete egy helyen (logikai pixelben).
///
/// A Material szövegstílusok (textTheme: titleLarge, bodyMedium, labelLarge…)
/// a saját méretüket adják; itt csak azok a méretek vannak, amelyeket a kód
/// kifejezetten felülír. Új rögzített méretet ide vegyél fel, beszédes
/// névvel, és a kódban mindig ezt használd.
abstract final class AppFontSizes {
  // --- Címek ---

  /// Oldalcím az AppBar-ban és a projekt fejlécében, a Projektek oldal
  /// szakaszcímei.
  static const double pageTitle = 18;

  /// Hibaoldal címe (pl. hiányzó Firebase beállítás).
  static const double errorScreenTitle = 20;

  // --- Oldalsó menü ---

  /// Az oldalsó menü pontjai (Összesítő, Keresés, projektek, felhasználó)
  /// és a nézetválasztó.
  static const double navItem = 13;

  // --- Feladatlista (feladatsor) ---

  /// A feladat címe a listában.
  static const double taskTileTitle = 13;

  /// A cím alatti hely (projekt / gyorslista) a listában.
  static const double taskTileContext = 12;

  /// A feladatsor jelei: dátum, címkék, sürgős, részfeladatok száma stb.
  static const double taskTileMeta = 12;

  /// Kibontott részfeladat a feladatsorban.
  static const double taskTileSubtask = 12;

  /// Üres lista szövege (pl. „Nincs feladat”).
  static const double taskListEmpty = 14;

  /// A „Kész (n)” szakasz fejléce a lista alján.
  static const double taskListCompletedHeader = 14;

  // --- Feladat szerkesztő (adatlap) ---
  // A fő mezők (cím, részfeladat, ismétlődés, hely) mérete: [taskField].

  /// Szakaszcímek az adatlapon (pl. Részfeladatok, Csatolmányok).
  static const double taskEditorSectionTitle = 14;

  /// Kész / Lezárva felirat az adatlap állapotsorában.
  static const double taskEditorStatusLabel = 14;

  /// Fülek az adatlapon (pl. Megjegyzések / Tevékenység).
  static const double taskEditorTabLabel = 14;

  /// Kapcsolós beállítás címe (pl. Sürgős).
  static const double taskEditorOptionTitle = 14;

  /// Kapcsolós beállítás magyarázata a cím alatt.
  static const double taskEditorOptionHint = 14;

  /// Kis súgószöveg a mezők alatt (pl. ismétlődés magyarázata).
  static const double taskEditorHint = 12;

  /// Az ismétlődés összefoglalója (pl. „Hetente”).
  static const double taskRecurrenceSummary = 14;

  /// Címke beviteli mező.
  static const double taskTagInput = 13;

  /// A címkeválasztó lap címe.
  static const double taskTagSheetTitle = 14;

  /// Csatolmány terület fő szövege (pl. „Húzd ide a fájlt”).
  static const double taskAttachmentText = 14;

  /// Csatolmány terület kis szövegei (méretkorlát, hiba).
  static const double taskAttachmentHint = 12;

  /// Formázott szöveg (feladat leírása, jegyzetek, kommentek) törzse.
  static const double richTextBody = 14;

  // --- Űrlapok és gombok ---

  /// A feladat adatlapjának fő mezői (cím, részfeladat, ismétlődés, hely).
  static const double taskField = 14;

  /// Kitöltött és körvonalas gombok felirata.
  static const double button = 14;

  /// Szöveges (TextButton) gombok felirata.
  static const double textButton = 14;

  // --- Kis elemek ---

  /// Napi cél számláló az AppBar-ban (pl. „3/5”).
  static const double dailyGoalCounter = 13;

  /// Címkefelhő címkéi.
  static const double tagCloud = 13;

  /// Címkefelhő címkéi tömör nézetben (oldalsáv).
  static const double tagCloudDense = 12;

  /// Számláló jelvény (pl. nyitott feladatok, olvasatlan értesítések).
  static const double countBadge = 12;

  /// Súgó buborék (tooltip).
  static const double tooltip = 12;

  /// Szűrő lehetőség mellett jobbra kiírt darabszám.
  static const double filterOptionCount = 12;

  /// Elhúzással előjövő művelet (pl. törlés) felirata.
  static const double swipeActionLabel = 12;

  /// Billentyűparancs jele (pl. „⌘K”) a Megjelenés beállításoknál.
  static const double shortcutKey = 10;

  // --- PDF export (időkimutatás) ---

  /// A PDF oldal címe.
  static const double pdfTitle = 16;

  /// A PDF táblázat fejléce és cellái.
  static const double pdfTable = 9;

  /// A PDF lábléce (oldalszám).
  static const double pdfFooter = 8;

  // Release-ek és roadmap.

  /// A release szekció fejlécében a név.
  static const double releaseTitle = 15;

  /// A release fejlécének adatai (dátum, darabszám, idő).
  static const double releaseMeta = 12;

  /// Állapot címke (Tervezett, Folyamatban, Kiadva).
  static const double releaseStatus = 11;

  /// A roadmap idővonalán a hónap / negyedév fejléc.
  static const double roadmapPeriod = 12;

  /// A roadmapen a release neve.
  static const double roadmapLabel = 12;

  /// A roadmap sávjának neve (projekt).
  static const double roadmapLane = 13;

  /// A projekt összefoglalójának számai (pl. nyitott feladatok).
  static const double summaryStatValue = 22;

  /// A számok alatti felirat az összefoglalóban.
  static const double summaryStatLabel = 12;

  /// Az oldalmenü projekt fejléce (← projekt neve).
  static const double navProjectHeader = 14;

  // --- Tömör stílus (gombok, kártyák) ---

  /// Darabszám jelvény (monospace).
  static const double countBadgeMono = 11;

  /// Feladattípus kódja a feladatsorban (HIBA, KÉRDÉS), monospace.
  static const double taskTypeCode = 11;

  /// Dátum és más adat a feladatsorban, monospace.
  static const double taskTileMetaMono = 11.5;

  /// Címke lapka a feladatsorban.
  static const double taskTileTag = 11.5;

  /// Állapot neve a feladatsorban (pötty mellett).
  static const double taskTileState = 12;

  /// Projektsor: jegyzetek és feladatok száma.
  static const double projectRowMeta = 12.5;

  /// Projektsor: utolsó frissítés (monospace).
  static const double projectRowUpdated = 12;
}
