# Architektúra és kódszervezés

## Mappaszerkezet

```
lib/
  main.dart                 belépési pont (Firebase init, ProviderScope)
  app.dart                  MaterialApp, téma, lokalizáció, router
  firebase_options.dart     a flutterfire configure generálja
  core/                     több feature által használt elemek
    providers/              a firebase_kit bekötése (auth, user store)
    router/                 útvonalak és bejelentkezés-védelem (go_router)
    theme/                  világos/sötét téma
    utils/                  dátumkezelés
    widgets/                közös UI: keret (navigáció), dialógusok, üres állapot
  features/
    auth/                   bejelentkezés, regisztráció, elfelejtett jelszó
    profile/                profil (név, email, jelszó)
    projects/               projektek és listák
    tasks/                  feladatok, részfeladatok, címkék, prioritás
    home/                   nyitólap (mai, közelgő, kritikus)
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
- A megjelenítési döntések (színek, ikonok, címkék szövege) a
  `presentation` rétegben vannak (pl. `priority_ui.dart`,
  `project_appearance.dart`); a domain csak kulcsot/értéket tárol.

## Állapotkezelés

[Riverpod 3](https://riverpod.dev): a Firestore valós idejű folyamai
`StreamProvider`-ekben élnek, így bármely eszközön végzett módosítás
azonnal megjelenik az összes képernyőn.

## Navigáció

[go_router](https://pub.dev/packages/go_router) `StatefulShellRoute`-tal:
három fül (Nyitólap, Projektek, Profil), mindegyik saját navigációs
veremmel. A `redirect` a bejelentkezési állapot alapján a
bejelentkezőképernyőre vagy a nyitólapra irányít.

## Offline működés

A Firestore helyi gyorsítótára be van kapcsolva (`FirebaseKit.initialize`).
Az írásokat a UI nem várja meg (`unawaited`), így hálózat nélkül is
azonnal frissül a felület, és a változások kapcsolat esetén
szinkronizálódnak.

## Material könyvtár

A Flutter 3.47 óta a Material widgetek a `material_ui` csomagban vannak
(`package:flutter/material.dart` elavult). A kód ezért a
`package:material_ui/material_ui.dart` importot használja.
