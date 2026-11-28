# Funkciók és ismert korlátok

## Minden platform

- **Projektek**: létrehozás, szerkesztés (név, szín, ikon), archiválás és
  visszaállítás.
- **Mappák** projekten belül: létrehozás, átnevezés, törlés. A projekt
  oldalán a mappák felül, egymás mellett jelennek meg (mappa ikonnal;
  telefonon vízszintesen görgethető sorban), alattuk a közvetlenül a
  projekthez tartozó feladatok. Egy mappára kattintva ugyanezen az oldalon
  a mappa feladatai jelennek meg (a mappa kiemelve), a fejléc pedig:
  vissza • projekt / mappa (telefonon két sorban); mappa megnyitásakor a vissza
  nyíl balról becsúszik, a projektnevet maga előtt jobbra tolja, és a
  „/ mappa” rész a név után kinyílik (visszafelé fordítva).
- **Feladatok / emlékeztetők**: létrehozás (gyors hozzáadás is), módosítás,
  törlés, kész állapot. Helyük lehet egy mappa, közvetlenül egy projekt,
  vagy projekt nélkül a **Gyors lista** (ez csak az összesítőn látszik).
  A hely a szerkesztőben módosítható; minden projekt alatt utolsóként
  „Új mappa…” is választható: mentéskor létrejön a mappa, és abba kerül a
  feladat.
  - A listában a feladat címe legfeljebb 2 sor, a többi „…”-tal levágva.
  - **Gyors hozzáadás**: a mezőbe írt cím Enterre azonnal a listába kerül
    (szerkesztő nélkül); a + gomb a teljes szerkesztőt nyitja.
  - **Jegyzet** formázással: címsorok (H1–H6), félkövér, dőlt, aláhúzott,
    link (az alapértelmezett böngészőben nyílik), felsorolás, számozott
    lista, kód (soron belüli és blokk).
  - **Részfeladatok**: a fő feladat mutatja a készültséget (pl. `2/5 · 40%`).
  - **Címkék**: csak a hozzáadottak látszanak; gépelés közben felajánlja a
    korábban elmentett, egyező címkéket.
  - **Sürgős** jelölés (prioritás helyett): piros zászló, és külön
    szegmens az összesítőn.
  - **Ismétlődés** (ütemezett feladat): naponta, hetente (a hét kiválasztott
    napjain), havonta, évente, mindegyik N-enként is (pl. „minden második
    csütörtökön” = 2 hetente, csütörtök). Teljesítéskor automatikusan
    létrejön a következő alkalom.
  - **Határidő**, opcionális időponttal (emlékeztető). Ha van dátum, csak
    az látszik (x-szel törölhető, ekkor visszajönnek a Ma / Holnap gombok);
    az időpont szöveges bevitellel adható meg.
  - Az adatlap fejlécében a kész pipa, az űrlap alján a törlés gomb van; a
    sürgős sornál csak a kapcsoló kattintható.
- **Összesítő** (Summary): keresztnéven köszön a fejlécben, a napi
  cél számlálóval egy sorban (magyarul a név utolsó
  tagja, angolul az első), gyors feladatfelvétel, majd a szegmensek:
  sürgős, Gyors lista, mai (és lejárt), közelgő (7 nap), a fejlécekben
  darabszám jelvénnyel. Az üres szekciók nem jelennek meg; ha egyik
  szekcióban sincs feladat, egy gőzölgő kávéscsésze grafika és a „Tarts egy
  kávészünetet!” felirat látszik, és az oldal ilyenkor nem görgethető.
- **Kipipálás**: a kipipált feladat áthúzva a helyén marad, és csak a
  lista/összesítő elhagyása után kerül át a lista alján lévő, alapból csukott
  **Lezárt feladatok** szekcióba.
- **Napi cél**: a jobb felső sarokban mindig látszik, hány feladatot
  végeztél el ma az 5-ből (`3/5`); a cél elérésekor zöld pipára vált.
  Változáskor csak a karika animál, a szám azonnal vált; a szélessége fix.
- **Keresés és szűrés**: szabad szavas keresés címben, címkében és
  leírásban (kis-/nagybetűtől és ékezettől függetlenül). Szűrők select
  formában: állapot (egy választható: nyitott / elvégzett / mind),
  sürgősség (egy választható), címke és projekt (több is választható). Desktopon és weben
  lenyíló menü, telefonon alulról felúszó panel.
- **Nemrég lezárt** (az oldalmenüben a Keresés alatt): a lezárt feladatok a
  lezárás ideje szerint csökkenő sorrendben, naponként csoportosítva
  (legfeljebb 100).
- **Címkefelhő** az oldalmenüben a projektek alatt: a 10 leggyakoribb
  címke; egy címkére kattintva a keresés nyílik meg arra szűrve. Ha több
  címke van, a „további N” gomb az összes címke oldalát nyitja meg.
- **Oldalmenü**: logó, Összesítő, Keresés, Nemrég lezárt, Projektek (a
  projektjeimmel, mellettük a nyitott feladatok száma jelvényben), Címkék,
  Beállítások. Telefonon fiókként nyílik. A logó egy szintben van a
  megnyitott oldal fejlécével.
- **Beállítások**: Profilom, Megjelenés (téma: rendszer / világos / sötét;
  nyelv: rendszer / English / Magyar, alapból a rendszer nyelve, ha az nem
  támogatott, akkor angol; mindkettő eszközönként tárolva), Névjegy (mindig az utolsó). Desktopon és weben az
  oldalmenü mellett almenüként jelennek meg, jobbra a kiválasztott oldallal
  (alapból az első nyílik meg); telefonon listából nyílnak külön oldalon.
- **Nyelvek**: angol és magyar, a rendszer nyelve szerint vagy a
  beállításokban választva; a bejelentkezés, regisztráció és elfelejtett
  jelszó oldalon a jobb felső sarokban is váltható.
- **Név**: a vezetéknév és a keresztnév külön mező (regisztrációkor és a
  profilban, a nyelv szokásos sorrendjében). A megszólítás mindig a
  keresztnév, nyelvtől függetlenül.
- **Projektek nézet**: aktív és archivált projektek.
- **Szinkronizálás** az eszközök között valós időben (Firestore), offline
  módban is működik: projektek, mappák, feladatok, címkék és a profil név.
  Ha a szerver elutasít egy írást (pl. nincsenek feltöltve a biztonsági
  szabályok), az app értesítést mutat. A szabályok feltöltése:
  `npx -y firebase-tools@13.29.1 deploy --only firestore:rules --project todo-list-app-93be7`.
- **Emlékeztetők és értesítések**: a határidőhöz emlékeztető állítható (a
  határidő idejében, vagy N perccel / órával / nappal előtte). A szerver
  push értesítést küld minden bejelentkezett eszközre, és az **Értesítések**
  oldalon (oldalmenü, olvasatlan jelvénnyel) is megjelenik. Részletek és
  beállítás: [notifications.md](notifications.md).
- **Napi cél**: a beállításokban állítható (alapból 5); a kipipált
  feladatok és részfeladatok is beleszámítanak.
- **Részfeladatok a listában**: a feladat kinyitható, a részfeladatok ott is
  kipipálhatók.
- **Összesítő**: szegmensenként legfeljebb 5 feladat, a többi a „További
  feladatok” linkkel a keresésben, a szegmensre szűrve.
- **Dátum- és időválasztó**: telefonon alulról felúszó panel, széles
  képernyőn párbeszédablak; az időpont szöveges bevitellel adható meg.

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
