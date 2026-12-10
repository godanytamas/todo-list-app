# Adatmodell (Cloud Firestore)

Minden adat a felhasználó saját ágában van, lapos kollekciókban:

```
users/{uid}            (profil: firstName, lastName)
  projects/{projectId}
  lists/{listId}
  tasks/{taskId}
  tags/{tagKey}
```

A lapos szerkezet miatt az összesítő lekérdezései (sürgős / mai /
közelgő) egyetlen egymezős szűrővel (`isDone == false`) megoldhatók,
összetett index nélkül.

## projects

| Mező | Típus | Leírás |
| --- | --- | --- |
| `name` | string | név |
| `colorValue` | int | ARGB szín |
| `iconKey` | string | ikon kulcs (pl. `work`, `home`) |
| `archived` | bool | archivált-e |
| `createdAt`, `updatedAt` | timestamp | szerveridő |

Projektet nem törlünk, csak archiválunk; az archivált projekt feladatai
nem jelennek meg a nyitólapon.

## lists

| Mező | Típus | Leírás |
| --- | --- | --- |
| `projectId` | string | szülő projekt |
| `name` | string | név |
| `createdAt`, `updatedAt` | timestamp | |

Lista törlésekor a listához tartozó feladatok is törlődnek.

## tasks

| Mező | Típus | Leírás |
| --- | --- | --- |
| `projectId`, `listId` | string | hova tartozik: mappa (mindkettő), közvetlenül a projekt (`listId` üres), Gyors lista (mindkettő üres) |
| `title`, `notes` | string | cím, jegyzet egyszerű szövegként (kereséshez, előnézethez) |
| `notesDelta` | string? | a formázott jegyzet Quill Delta JSON-ként |
| `isDone` | bool | elvégezve |
| `isUrgent` | bool | sürgős feladat (régi adatoknál hiányzik: a `priority` = `critical`/`high` sürgősnek számít) |
| `recurrence` | map? | ütemezett feladat: `{unit: day/week/month/year, interval: N, weekdays: [1..7]}` |
| `nextId` | string? | ismétlődő feladat teljesítésekor létrejött következő alkalom azonosítója |
| `dueDate` | timestamp? | határidő / emlékeztető időpont |
| `hasDueTime` | bool | igaz, ha a `dueDate` konkrét időpont |
| `tags` | string[] | címkék nevei |
| `subtasks` | map[] | `{id, title, isDone}` |
| `timeEntries` | map[] | ráfordított idő: `{id, uid, minutes, day: 'yyyy-MM-dd', note, createdAt}` |
| `releaseId` | string? | a projekt release-e (null: Backlog), lásd `releases` és docs/releases.md |
| `createdAt`, `updatedAt`, `completedAt` | timestamp | |

A részfeladatok a feladat dokumentumában vannak, így egy feladat és
részfeladatai mindig együtt, atomikusan frissülnek. A fő feladat
készültsége: `elvégzett részfeladatok / összes részfeladat`.

## tags

A dokumentum azonosítója a címke kisbetűs neve (duplikáció ellen), a
`name` mező az eredeti írásmódot őrzi. Egy feladat mentésekor az új
címkék automatikusan bekerülnek ide, és legközelebb a listából
választhatók.

## Ismétlődő (ütemezett) feladatok

Egy ütemezett feladat teljesítésekor (`TasksRepository.setDone`) a régi
példány kész lesz, és létrejön egy új, kipipálatlan példány a következő
határidővel (`Recurrence.nextDue`): a határidő utáni első alkalom, ami már
nem esik mára vagy korábbra. A részfeladatok kipipálatlanul másolódnak. A
pipa visszavonásakor a még el nem végzett következő példány törlődik.

## Ráfordított idő

A feladat `timeEntries` tömbjében tároljuk. A bejegyzéseket a
`TimeEntriesRepository` `arrayUnion` / `arrayRemove` művelettel írja, a
feladat mentése nem érinti őket, így két tag egyidejű rögzítése sem írja
felül egymást, és a meglévő `tasks` szabályok elegendők. A havi kimutatás
(`/time-report`) a látható feladatok bejegyzéseiből számol a kliensen
(`MonthlyTimeReport`), alapból a saját időre, megosztott projektben
„Mindenki” nézettel. Törölt feladat bejegyzései a kimutatásból is eltűnnek.
