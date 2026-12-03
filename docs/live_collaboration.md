# Jegyzetek közös szerkesztése (valós időben)

Ha egy megosztott projekt jegyzetét egyszerre többen szerkesztik, a
változások fél másodpercen belül megjelennek a többieknél, és senki
módosítása nem írja felül a másikét. A jegyzet fölött látszik, ki van még
benne, a szövegben pedig a többiek színes kurzora a nevükkel.

## Hogyan működik

- **Élő csatorna: Firebase Realtime Database**, `live/{noteId}` alatt:
  - `history/r0000000042` – sorszámozott változásnapló (Quill Delta). Egy
    sorszámra csak egy bejegyzés kerülhet (tranzakció), így a sorrend
    mindenkinél ugyanaz.
  - `checkpoint` – tömörített állapot; minden 100. változásnál frissül, és
    az egy körrel régebbi napló törlődik.
  - `presence/{uid}` – ki van bent, hol a kurzora (kapcsolat bontásakor
    automatikusan törlődik).
  - `editor` – szerkesztési zár a jelszóval zárolt jegyzetekhez.
- **Összefésülés: operational transformation** (mint a Google Docs és a
  Firepad). A Quill Delta beépített `transform` műveletével a saját, még
  el nem fogadott változások és a beérkezők egymáshoz igazodnak. Kód:
  `lib/features/notes/data/live/` (`note_ot_client.dart` az algoritmus,
  `note_live_session.dart` a hálózat, `live_document.dart` a Quill
  bekötés). A visszavonás (undo) csak a saját változásokat vonja vissza.
- **Kötegelés:** egyszerre legfeljebb egy írás van úton; a közben gépelt
  szöveg ~0,6 másodpercenként egyben megy ki.
- **A Firestore marad az igazság forrása.** A végleges tartalmat a változás
  szerzője menti a jegyzet dokumentumába (2 mp-cel az utolsó változás után
  és bezáráskor). A `liveRev` mező miatt egy lemaradt eszköz nem írhat
  vissza régebbi állapotot. A `liveEpoch` új „korszakot” kezd, ha a
  tartalom az élő csatornán kívül változik (zárolás, titkosított
  szerkesztés): ilyenkor a régi élő állapot törlődik.
- **Internet nélkül** a már megnyitott jegyzet szerkeszthető marad; az el
  nem küldött változások az eszközön is megmaradnak, és a következő
  megnyitáskor kimennek. Ha megnyitáskor nincs élő kapcsolat, a
  hagyományos szerkesztő nyílik (sáv jelzi).

## Zárolt (titkosított) jegyzetek

A szerver nem látja a tartalmukat, ezért élő összefésülés nem lehetséges.
Helyette szerkesztési zár: aki először nyitja meg, szerkeszti; a többiek
olvasható nézetben látják, hogy „X szerkeszti…”, és a mentett változásait.
Amikor kilép, a következő automatikusan átveszi (a friss tartalommal). A
zárat 30 mp-enként frissíti; ha 90 mp-ig nem, átvehető.

## Jogosultság

A Realtime Database szabályai (`database.rules.json`) a
`noteAccess/{noteId}/{uid}` alapján engednek. Ezt csak a Cloud Functions
írja a Firestore jegyzet `access` mezőjéből:

- `syncNoteLiveAccess` – Firestore trigger a `notes/{id}` írásakor
  (tagváltozás, törléskor az élő adat törlése);
- `joinLiveNote` – hívható függvény; az app akkor hívja, ha a csatorna
  „permission-denied” hibát ad (például a régebben létrehozott
  jegyzeteknél).

## Beállítás (egyszer)

1. Firebase Console → Build → Realtime Database → Create database,
   hely: **Belgium (europe-west1)**, „locked mode”.
2. `flutterfire configure` (hogy a `firebase_options.dart` megkapja a
   `databaseURL`-t; enélkül is működik, az app a
   `todo-list-app-93be7-default-rtdb.europe-west1` címet használja).
3. `firebase deploy --only database,functions,firestore`
