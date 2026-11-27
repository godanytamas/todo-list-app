# Adatmodell (Cloud Firestore)

Minden adat a felhasználó saját ágában van, lapos kollekciókban:

```
users/{uid}
  projects/{projectId}
  lists/{listId}
  tasks/{taskId}
  tags/{tagKey}
```

A lapos szerkezet miatt a nyitólap lekérdezései (mai / közelgő /
kritikus) egyetlen egymezős szűrővel (`isDone == false`) megoldhatók,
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
| `priority` | string | `none` / `low` / `medium` / `high` / `critical` |
| `dueDate` | timestamp? | határidő / emlékeztető időpont |
| `hasDueTime` | bool | igaz, ha a `dueDate` konkrét időpont |
| `tags` | string[] | címkék nevei |
| `subtasks` | map[] | `{id, title, isDone}` |
| `createdAt`, `updatedAt`, `completedAt` | timestamp | |

A részfeladatok a feladat dokumentumában vannak, így egy feladat és
részfeladatai mindig együtt, atomikusan frissülnek. A fő feladat
készültsége: `elvégzett részfeladatok / összes részfeladat`.

## tags

A dokumentum azonosítója a címke kisbetűs neve (duplikáció ellen), a
`name` mező az eredeti írásmódot őrzi. Egy feladat mentésekor az új
címkék automatikusan bekerülnek ide, és legközelebb a listából
választhatók.
