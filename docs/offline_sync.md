# Offline mód és ütközéskezelés

## Offline mód

A Firestore helyi gyorsítótára be van kapcsolva (`FirebaseKit.initialize`),
így az app hálózat nélkül is teljesen használható: minden írás azonnal
megjelenik a felületen, és a kapcsolat visszatértekor felmegy a szerverre.

**Jelzés:** az app tetején egy sáv (`SyncStatusBar`, minden képernyő
fölött):

| Állapot | Mikor | Szín |
| --- | --- | --- |
| Offline mód | a Firestore 3 mp óta nem éri el a szervert; a várakozó változások száma is látszik | `AppColors.syncOffline` |
| Szinkronizálás | a kapcsolat visszatért, a függő változások felmennek | `AppColors.syncSyncing` |
| Minden szinkronizálva | 3 mp-ig, a függő változások felérése után | `AppColors.syncDone` |
| Ütközés | valaki felülírta egy változásunkat; „Megnézem” | `AppColors.syncConflict` |

- A kapcsolat a saját profil dokumentum figyeléséből derül ki
  (`onlineProvider`: ha a pillanatkép a gyorsítótárból jön, nincs
  kapcsolat). Az offline állapot csak 3 mp után jelenik meg, hogy
  induláskor és rövid megszakadáskor ne villogjon.
- A várakozó írások számát a `SyncErrors.pending` adja (minden
  `TypedCollection` írás ezen megy át).

**Jegyzet képernyő:** a felső sáv itt is látszik, és emellett a fejlécben,
a jegyzet címe után egy jelző mutatja az állapotot (`NoteSyncIndicator`): zöld korongban
pipa, ha a jegyzet minden változása a szerveren van; forgó jelző, amíg egy
változás felmegy (Firestore vagy az élő csatorna); piros korongban „x”,
ha nincs kapcsolat, vagy a mentés nem sikerült. A korongok körül
világosabb gyűrű van. Az ütközés sávja itt is látszik; külön offline
üzenet a szerkesztő fölött nincs.

Offline a jegyzet a hagyományos szerkesztőben nyílik (nem vár az élő
csatornára). Ennek mentése új élő korszakot kezd, de a szerkesztő a
helyén marad: csak élő munkamenetben indul újra a közös szerkesztés.

## Ütközéskezelés a megosztott adatoknál

### 1. Mezőszintű mentés

A feladat mentése (`TasksRepository.save` a `previous`-szal) csak a
ténylegesen megváltozott **mezőcsoportokat** írja (lásd `TaskSync`:
cím, leírás, állapot, sürgős, típus, felelős, határidő+ismétlődés,
címkék, részfeladatok, mellékletek). Ha ketten ugyanazt a feladatot
szerkesztik, de más-más részét (pl. egyikük offline), mindkét változás
megmarad.

### 2. Szinkron bélyegek

Minden írás a megváltozott csoportokhoz bélyeget tesz a dokumentum
`sync.<csoport>` mezőjébe (`FieldSync`, `firebase_kit`):

| kulcs | jelentés |
| --- | --- |
| `b` | a szerkesztés alapjának hash-e (amiből a módosítás indult) |
| `h` | az új érték hash-e |
| `w` | az író eszköz azonosítója (telepítésenként, `syncDeviceId`) |
| `u` | az író felhasználó |
| `m` | összefésült írás (a jegyzetek élő szerkesztése) |

### 3. Mentés előtti ellenőrzés (feladat adatlap)

Mentéskor a helyi adatok alapján kiderül, ha amióta az adatlapot
megnyitottuk, más is módosította ugyanazt a csoportot. Ilyenkor alsó lap
(széles képernyőn párbeszédablak) kérdezi meg, melyik változat maradjon
(„Az enyém mentése” / „Az övé maradjon”). A többi változás mindenképp
mentődik.

### 4. Utólagos felismerés (offline szerkesztés után)

Ha valaki offline szerkesztett, a változása a kapcsolat visszatértekor
ér fel, és felülírhatja a közben mentett változásunkat. Ezt az eszköz a
saját írásainak naplójából ismeri fel (`SyncConflictsNotifier`, a napló
az eszközön van, 14 napig):

- minden saját írás csoportonként a naplóba kerül, és figyeljük a
  dokumentumot;
- ha a csoportot más írta felül, és a bélyege szerint **nem a mi
  értékünkből indult** (`b` ≠ a mi hash-ünk), az ütközés;
- ha a mi értékünkre épített, ugyanarra állította, vagy összefésült írás
  volt (élő jegyzet), rendben van.

Így mindig az értesül, akinek a változása elveszett. Az ütközés a sávon
jelenik meg; a lapon mindegyiknél látszik a saját és a jelenlegi
változat, és hogy ki módosította. „Az enyém visszaállítása” a saját
változatot írja vissza, „Jelenlegi megtartása” elveti.

### Jegyzetek

- A nyílt jegyzetek tartalmát élő szerkesztésnél az operational
  transformation fésüli össze (lásd `live_collaboration.md`); ezek az
  írások összefésültnek (`m`) számítanak.
- Ha nincs élő kapcsolat (pl. offline), a hagyományos szerkesztő mentése
  bélyeget kap, így ha egy régebbi állapotból írja felül a tartalmat, a
  többiek ütközésként látják, és visszaállíthatják a sajátjukat.
- A cím átnevezése is követett.
- A jelszóval zárolt (titkosított) jegyzeteket a szerkesztési zár védi,
  azokat nem követjük.

### Projektek

A projekt adatait (név, szín, ikon) csak a tulajdonos szerkeszti, a tagok
a munkafolyamat állapotait; ezek ritkán ütköznek, és a Firestore
szabályai csak a felsorolt mezők írását engedik, ezért a projektek nem
kapnak bélyeget.

## Kód

- `packages/firebase_kit/lib/src/firestore/field_sync.dart` – kanonikus
  értékek, hash, bélyegek, `SyncWriter`.
- `lib/features/tasks/data/task_sync.dart` – a feladat mezőcsoportjai.
- `lib/features/sync/` – kapcsolatfigyelés, napló, ütközésfelismerés,
  sáv és döntési lap.
