# Funkciók és ismert korlátok

## Minden platform

- **Projektek**: létrehozás, szerkesztés (név, szín, ikon), archiválás és
  visszaállítás.
- **Listák** projekten belül: létrehozás, átnevezés, törlés.
- **Feladatok / emlékeztetők** listában: létrehozás (gyors hozzáadás is),
  módosítás, törlés, kész állapot.
  - **Részfeladatok**: a fő feladat mutatja a készültséget (pl. `2/5 · 40%`).
  - **Címkék**: az új címke elmentődik, legközelebb listából választható.
  - **Prioritás**: nincs, alacsony, közepes, magas, kritikus.
  - **Határidő**, opcionális időponttal (emlékeztető).
- **Összesítő** (Summary): mai (és lejárt), közelgő (7 nap) és kritikus feladatok.
- **Kipipálás**: a kipipált feladat áthúzva a helyén marad, és csak a
  lista/összesítő elhagyása után kerül át a lista alján lévő, alapból csukott
  **Lezárt feladatok** szekcióba.
- **Oldalmenü**: logó, Összesítő, Projektek (a projektjeimmel), Beállítások →
  Profilom. Telefonon fiókként nyílik.
- **Nyelvek**: angol és magyar, a rendszer nyelve szerint.
- **Projektek nézet**: aktív és archivált projektek.
- **Szinkronizálás** az eszközök között valós időben (Firestore), offline
  módban is működik.

## Fiók

A specifikáció a fiókkezelést a Web alatt sorolja fel, de mivel a
szinkronizáláshoz fiók kell, ezek **minden platformon** elérhetők:

- regisztráció email-címmel (megerősítő levéllel),
- bejelentkezés, elfelejtett jelszó,
- profil: név, jelszó, email-cím módosítása.

## Ismert korlátok / következő lépések

- **Email-cím módosítás**: a Firebase beépített megoldása egy megerősítő
  **linket** küld az új címre (nem begépelendő kódot). Számjegyes kódhoz
  Cloud Function + email-küldő szolgáltatás kellene.
- **Emlékeztető értesítések**: az időpont elmentődik és megjelenik, de
  rendszer-értesítés még nincs (következő kör:
  `flutter_local_notifications`).
- Windows és Web: a kód és a platformmappák készen állnak, de ezeken még
  nem volt tesztelés.
