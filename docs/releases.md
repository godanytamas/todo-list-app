# Release-ek és roadmap

Állapot: 2026-12-10. Pro funkció (Team csomagban is), a projekt
tulajdonosának (csapatprojektnél a csapatnak) a csomagja dönt, így a
vendégek is használhatják a fizetős projektben.

## Adatmodell

`releases/{id}` (közös kollekció, mint a `tasks` és a `notes`):

| Mező | Típus | Leírás |
| --- | --- | --- |
| `projectId` | string | a projekt (release csak projekten belül van, nem ível át) |
| `access` | string[] | a projekt tagjainak másolata (a szerver `syncAccess` tartja karban) |
| `name` | string | név, pl. `v1.2` (1–200 karakter) |
| `status` | string | `planned` \| `inProgress` \| `released` |
| `startDate` | timestamp? | kezdés (ha van: sáv a roadmapen, különben mérföldkő) |
| `targetDate` | timestamp? | céldátum |
| `colorValue` | int? | saját szín (null: a projekt színe) |
| `notes`, `notesDelta` | string | leírás / release notes (egyszerű szöveg és Quill Delta) |
| `attachments` | map[] | dokumentumok (mint a feladat csatolmányai, legfeljebb 10) |
| `releasedAt` | timestamp? | a „kiadva” állapotba váltás ideje |
| `createdBy`, `updatedBy`, `createdAt`, `updatedAt` | | |

A feladat `releaseId` mezője köti a feladatot a release-hez (egyszerre
legfeljebb egy). Ami nincs release-ben, az a Backlog. Gyors listás feladatnak
nincs release-e. Az ütközésfelismerésben a `release` külön mezőcsoport.

Haladás = kész (vagy lezárt) / összes feladat, mellette a feladatokra logolt
idő összege. A lezárt (nem releváns) feladatok a release nézetben nem
látszanak.

## Szerveroldali ellenőrzés

- `firestore.rules`: release létrehozása és módosítása csak akkor, ha a
  projekten `ownerTier` fizetős és nem járt le (`projectAllowsReleases`),
  a projekt írható, az `access` = a projekt tagjai, és a projekt nem
  változik. Törölni a csomagtól függetlenül lehet (visszaváltás utáni
  takarítás). Feladat `releaseId`: csak ugyanannak a projektnek egy létező
  release-e, fizetős projektben; kivenni (null) mindig lehet, a meglévő
  érték változatlanul hagyása free csomagban sem tiltott.
- `storage.rules`: `users/{uid}/releases/{releaseId}/{file}` ugyanúgy, mint
  a feladat csatolmányai (billTo, kvóta, csapat közös kvótája).
- `functions/index.js`: `onAttachmentUploaded` / `onAttachmentDeleted` a
  release dokumentumokat is a projekt tulajdonosának (csapatnak) a
  `storageBytes` számlálójába írja; `syncAccess` és a fióktörlés a
  `releases` kollekciót is kezeli.
- `functions/tiers.js` és `tier.dart`: új `releases` jelző (free: false).

Visszaváltás free-re: semmi nem törlődik, a release-ek olvashatók, de nem
módosíthatók; a nézetek Pro tájékoztatót mutatnak.

## Felület

- Projekt oldal nézetváltója: Lista, Board (csak széles képernyőn),
  Release-ek, Roadmap. Pro nélkül az utóbbi kettő lakattal, Pro
  tájékoztatóval. A választás eszközönként megmarad (`projectViews`).
- Release nézet (`ReleaseBoard`): összecsukható szekciók (név, állapot,
  céldátum – lejártan pirosan –, haladás sáv, darabszám, logolt idő), alattuk
  a feladatok; legalul a Backlog. Áthúzás release-ek és a Backlog között
  (telefonon hosszú nyomással). „Kiadottak elrejtése” kapcsoló.
- Release adatlap: `/project/:projectId/release/:releaseId` – név, leírás,
  dokumentumok, állapot (azonnal mentődik), dátumok, szín, a release
  feladatai (hozzáadás a Backlogból, vissza a Backlogba), törlés (a feladatok
  a Backlogba kerülnek). A többi a Mentés gombbal.
- Feladat adatlapja: „Release” választó (fizetős projektben).
- Roadmap (`RoadmapView`): széles képernyőn idővonal havi / negyedéves
  skálával, a mai nap vonalával; mérföldkő (◆) vagy sáv a haladással;
  a dátum nélküliek külön listában. Telefonon függőleges lista
  időszakonként. Koppintásra az adatlap nyílik.
- Összesített roadmap: `/roadmap` (oldalmenü → Roadmap), projektenként egy
  sáv, csak a fizetős projektekből.

## Deploy

```sh
npx -y firebase-tools@13.29.1 deploy --only firestore:rules,storage,functions --project todo-list-app-93be7
```

Index nem kell (az `access` array-contains + `projectId` egyenlőség
automatikusan megy).

## r84 (2026-12-11)

- New status `readyToRelease` ("Ready to release", green) listed before `inProgress` in the status picker (enum order: planned, readyToRelease, inProgress, released). Released is now sky blue so the two don't clash. firestore.rules `validRelease` accepts it (deploy rules). The summary's current release prefers ready, then in progress.
