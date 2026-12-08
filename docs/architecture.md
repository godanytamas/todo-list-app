# Architektúra és kódszervezés

## Mappaszerkezet

```
lib/
  main.dart                 belépési pont (Firebase init, ProviderScope)
  l10n/                     fordítások (app_en.arb, app_hu.arb) és a generált kód
  app.dart                  MaterialApp, téma, lokalizáció, router
  firebase_options.dart     a flutterfire configure generálja
  core/                     több feature által használt elemek
    providers/              a firebase_kit bekötése (auth, user store)
    l10n/                   `context.l10n` segéd a fordításokhoz
    router/                 útvonalak és bejelentkezés-védelem (go_router)
    theme/                  világos/sötét téma
    settings/               eszközön tárolt beállítások (téma; shared_preferences)
    utils/                  dátumkezelés, nevek
    widgets/                közös UI: keret (navigáció), dialógusok, üres állapot
  features/
    auth/                   bejelentkezés, regisztráció, elfelejtett jelszó
    profile/                profil (név, email, jelszó); a beállításokban jelenik meg
    projects/               projektek és listák
    tasks/                  feladatok, részfeladatok, címkék, sürgős, ismétlődés
    home/                   összesítő (sürgős, gyors lista, mai, közelgő)
    search/                 keresés, szűrés, címkefelhő, összes címke
    goals/                  napi cél (ma elvégzett feladatok számlálója)
    navigation/             keret és oldalmenü (Összesítő, Projektek, Beállítások)
    settings/               beállítások (Profilom, Megjelenés, Névjegy)
packages/
  firebase_kit/             újrafelhasználható Firebase könyvtár
docs/                       dokumentáció
```

## Rétegek egy feature-ön belül

Minden feature ugyanazt a felosztást követi, így a **feature logika és a UI
el van választva**:

| Réteg | Tartalom | Függ |
| --- | --- | --- |
| `domain/` | tiszta Dart modellek (pl. `TodoTask`, `Project`), üzleti szabályok (pl. készültség %) | semmitől |
| `data/` | repository-k: modell ⇄ Firestore leképezés a `firebase_kit` segítségével | domain, firebase_kit |
| `application/` | Riverpod providerek, rendezés, szűrés, validáció, hibaüzenetek | domain, data |
| `presentation/` | képernyők és widgetek | application, domain |

Szabályok:

- A `presentation` réteg sosem hív közvetlenül Firebase-t, csak
  providereken/repository-kon keresztül.
- A `domain` és `application` rétegben nincs widget import, ezért ezek UI
  nélkül tesztelhetők (`test/features/...`).
- A megjelenítési döntések (ikonok, címkék szövege) a `presentation`
  rétegben vannak (pl. `recurrence_picker.dart`, `project_appearance.dart`);
  a domain csak kulcsot/értéket tárol.
- **Színek**: minden rögzített szín egy helyen, a
  `lib/core/theme/app_colors.dart` fájlban (`AppColors.brand` = `#003049`,
  sürgős, siker, projekt paletta). A téma (`AppTheme`) a brand színből
  számolja a színsémát; világos módban a primary maga a brand szín.

## Állapotkezelés

[Riverpod 3](https://riverpod.dev): a Firestore valós idejű folyamai
`StreamProvider`-ekben élnek, így bármely eszközön végzett módosítás
azonnal megjelenik az összes képernyőn.

## Navigáció

[go_router](https://pub.dev/packages/go_router) `ShellRoute`-tal. A keret
(`features/navigation`) széles képernyőn állandó oldalmenüt, telefonon
fiókot (drawer) mutat:

- logó, **Összesítő** (Summary),
- **Projektek** szekciócím (kattintva a projektek áttekintője, `+` új
  projekt), alatta a nem archivált projektek,
- **Beállítások** → *Profilom*.

Navigáláskor a tartalom képernyője újraépül. Ezt használja ki a lista és a
főoldal: a kipipált feladat a képernyő elhagyásáig a helyén marad, utána a
lista alján lévő, alapból csukott **Lezárt feladatok** szekcióba kerül.

A `redirect` a bejelentkezési állapot alapján a bejelentkezőképernyőre vagy
a főoldalra irányít.

## Többnyelvűség

Angol és magyar, a rendszer nyelve szerint (más nyelvnél angol). A szövegek
a `lib/l10n/app_en.arb` (sablon) és `app_hu.arb` fájlokban vannak; a Flutter
ezekből generálja az `AppLocalizations` osztályt (`flutter gen-l10n`, vagy
automatikusan `flutter run`/`pub get` közben). Használat:
`context.l10n.navHome`. Új szövegnél mindkét ARB fájlba kell kulcs.

## Offline működés

A Firestore helyi gyorsítótára be van kapcsolva (`FirebaseKit.initialize`).
Az írásokat a UI nem várja meg (`unawaited`), így hálózat nélkül is
azonnal frissül a felület, és a változások kapcsolat esetén
szinkronizálódnak.

Az app tetején egy sáv jelzi az offline módot, a szinkronizálást és a
megosztott adatok ütközéseit; a feladatok mentése mezőszintű, az
ütközéseket a felhasználó dönti el. Részletek: `offline_sync.md`.

## Material könyvtár

A Flutter 3.47 óta a Material widgetek a `material_ui` csomagban vannak
(`package:flutter/material.dart` elavult). A kód ezért a
`package:material_ui/material_ui.dart` importot használja.

## Előfizetés (Free / Pro)

Csomagok, korlátok, a `subscriptions/{uid}` modell, a kézi aktiváló végpont
és a platformszabályok: `subscriptions.md`.
