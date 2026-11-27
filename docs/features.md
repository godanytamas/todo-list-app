# Funkciók és ismert korlátok

## Minden platform

- **Projektek**: létrehozás, szerkesztés (név, szín, ikon), archiválás és
  visszaállítás.
- **Mappák** projekten belül: létrehozás, átnevezés, törlés. A projekt
  oldalán a mappák felül, egymás mellett jelennek meg (mappa ikonnal),
  alattuk a közvetlenül a projekthez tartozó feladatok.
- **Feladatok / emlékeztetők**: létrehozás (gyors hozzáadás is), módosítás,
  törlés, kész állapot. Helyük lehet egy mappa, közvetlenül egy projekt,
  vagy projekt nélkül a **Gyors lista** (ez csak az összesítőn látszik).
  A hely a szerkesztőben módosítható.
  - **Jegyzet** formázással: címsorok (H1–H6), félkövér, dőlt, aláhúzott,
    link (az alapértelmezett böngészőben nyílik), felsorolás, számozott
    lista, kód (soron belüli és blokk).
  - **Részfeladatok**: a fő feladat mutatja a készültséget (pl. `2/5 · 40%`).
  - **Címkék**: az új címke elmentődik, legközelebb listából választható.
  - **Prioritás**: nincs, alacsony, közepes, magas, kritikus.
  - **Határidő**, opcionális időponttal (emlékeztető).
- **Összesítő** (Summary): keresztnéven köszön (magyarul a név utolsó
  tagja, angolul az első), gyors feladatfelvétel, Gyors lista, mai (és
  lejárt), közelgő (7 nap) és kritikus feladatok, a fejlécekben
  darabszám jelvénnyel.
- **Kipipálás**: a kipipált feladat áthúzva a helyén marad, és csak a
  lista/összesítő elhagyása után kerül át a lista alján lévő, alapból csukott
  **Lezárt feladatok** szekcióba.
- **Oldalmenü**: logó, Összesítő, Projektek (a projektjeimmel), Beállítások.
  Telefonon fiókként nyílik.
- **Beállítások**: Profilom, Megjelenés (téma: rendszer / világos / sötét,
  eszközönként tárolva), Névjegy (mindig az utolsó). Desktopon és weben az
  oldalmenü mellett almenüként jelennek meg, jobbra a kiválasztott oldallal
  (alapból az első nyílik meg); telefonon listából nyílnak külön oldalon.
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
