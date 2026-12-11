# Navigáció (oldalmenü)

2026-12-10 óta az oldalmenü két állapotú.

## Felépítés

1. Logó és csomag jelvény.
2. Nézetválasztó (csak ha csapattag vagy): saját projektek vagy egy csapat.
   Váltáskor a `/projects` oldal nyílik, és az egész menü frissül.
3. Fix menüpontok: Keresés, Értesítések, Időkimutatás.
4. Változó rész:
   - **Nincs projekt kiválasztva** (`/projects`, keresés stb.): a választott
     nézet projektjei (személyes nézetben alattuk a velem megosztottak).
     A tartalomban is a projektlista látszik; ez a nyitóoldal.
   - **Projektben** (`/project/:id/...`, `/task/:id`): „← projekt neve”
     (vissza a projektekhez), majd a projekt oldalai és a projekt címkéi.
5. Alul a felhasználó (beállítások).

## Projekt oldalai (`ProjectSection`)

| Oldal | Cím | Megjegyzés |
|---|---|---|
| Összefoglaló | `/project/:id` | számok, aktuális release, következő 5 feladat, legutóbbi 3 jegyzet |
| Jegyzetek | `/project/:id/notes` | lista (`NoteRow`), archivált jegyzetek linkje |
| Feladatok | `/project/:id/tasks` | Nyitott / Nemrég lezárt fül (a projekt lezárt feladatai) |
| Board | `/project/:id/board` | csak széles képernyőn; telefonon a lista jelenik meg |
| Release-ek | `/project/:id/releases` | Pro; anélkül lakat a menüben és tájékoztató |
| Roadmap | `/project/:id/roadmap` | Pro |

A címkék gyűjtőként jelennek meg a menüben (a projekt feladatainak
címkéi). Kattintásra a feladatok (board-on a board) `?tag=` szűréssel
nyílnak; a kiemelt címkére újra kattintva megszűnik a szűrés.

A kiemelt menüpontot a címből számolja a `projectLocation()`
(`project_view.dart`): jegyzet → Jegyzetek, release adatlap → Release-ek,
projekt beállítások → egyik sem.

## Megjelenés (r71, 2026-12-10)

- A projektlista, az összefoglaló, a jegyzetek, a release-ek és a roadmap
  középen, `PageWidth.content` szélességgel (`PageGutterBuilder`).
- A projekt oldalain nincs szakaszcím. Az összefoglaló szakaszcímei
  `labelLarge` stílusúak (mint az időkimutatásban).
- Feladatok: Nyitott / Nemrég lezárt két `ChoiceChip`, balra, a többi
  szűrővel egy sorban.
- Jegyzetek és release-ek: az „Új …” gomb jobbra, `TextButton` „+” ikonnal.
- Release nézet: nincs Backlog lista; meglévő feladatot a release
  adatlapján lehet hozzáadni. A release mindig a projekt színét használja.
- A projekt roadmapje széles képernyőn is függőleges lista; Hónapok /
  Negyedévek két külön gomb.

## Ami kikerült a menüből

- Összesítő (`/home`), Nemrég lezárt (`/recently-done`), összesített
  roadmap (`/roadmap`), globális címkefelhő. Az útvonalak megmaradtak (régi
  linkek), de a menüből nem érhetők el.
- A projekt oldal nézetváltója (Lista/Board/Release/Roadmap) és a
  `projectViews` beállítás; helyette a projekt menü.

Telefonon ugyanez a menü fiókként (drawer) nyílik; a csapatválasztó ott
alsó lapon nyílik.

## r78 (2026-12-11)

- Sidebar badges: Notes = non-archived notes; Releases and Roadmap = planned + in-progress releases (hidden while the section is locked).
- Pro tier badge shows a crown (`LucideIcons600.crown`).
- Empty list / section text: `EmptyListText` (core/widgets/empty_state.dart), gray and centered, everywhere.
- Destructive settings actions (sign out, delete profile, leave/delete team): `DangerCard` (white card, red icon + text on the left, task-card hover).
- `AdaptiveForm` gives text buttons (Cancel) the same height as the filled submit button.
- Project editor: custom color (`HsvColorPicker`, hex field) and uploaded icon (PNG/SVG, max 48 KB). The upload is stored inline in `iconKey` as a data URI (`data:image/png;base64,…`), so no Storage or rules change; rendered by `ProjectCustomIcon` (flutter_svg for SVG).
