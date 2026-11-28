# Emlékeztetők és push értesítések

## Hogyan működik

1. A feladat adatlapján a határidő mellett **emlékeztető** állítható:
   a határidő idejében, vagy N perccel / órával / nappal előtte.
   Időpont nélküli határidőnél a nap 9:00 a viszonyítási pont.
2. Mentéskor a feladat dokumentumába kerül a `remindAt` időpont és
   `reminderSent: false`.
3. A `functions/` mappában lévő Cloud Function (`sendDueReminders`)
   percenként lefut, és az esedékes emlékeztetőkre:
   - bejegyzést ír a `users/{uid}/notifications` kollekcióba (ez az app
     **Értesítések** oldala, minden eszközön ugyanaz),
   - push értesítést küld a felhasználó minden eszközére
     (`users/{uid}/devices/{token}`),
   - a feladatot kiküldöttnek jelöli.
4. Az app bejelentkezés után engedélyt kér, és regisztrálja az eszköz
   push tokenjét; kijelentkezéskor törli.

A 15 percnél régebben esedékes emlékeztetőt a szerver nem küldi ki (pl. egy
múltbeli feladat utólagos szerkesztése után).

## Beállítás (egyszer kell)

1. **Firebase Blaze csomag** (a Cloud Functions ütemezett futtatásához):
   Firebase konzol → Usage and billing → Modify plan → Blaze.
2. **Apple (iOS, macOS) push**:
   - Apple Developer → Certificates, Identifiers & Profiles → Keys → új kulcs
     „Apple Push Notifications service (APNs)” jogosultsággal, a `.p8` fájl
     letöltése (Key ID és Team ID kell hozzá).
   - Firebase konzol → Project settings → Cloud Messaging → Apple app
     configuration → APNs Authentication Key feltöltése.
   - Xcode: `ios/Runner.xcworkspace` (és `macos/Runner.xcworkspace`) →
     Runner target → Signing & Capabilities → **+ Capability** →
     **Push Notifications**, valamint **Background Modes** →
     *Remote notifications*.
3. **Web push** (opcionális): Firebase konzol → Project settings → Cloud
   Messaging → Web Push certificates → Generate key pair, a kulcsot a
   `lib/core/config/push_config.dart` `webPushVapidKey` értékébe kell írni.
4. **Feltöltés** a projekt mappájából:

   ```sh
   cd functions && npm install && cd ..
   npx -y firebase-tools@13.29.1 deploy --only functions,firestore --project todo-list-app-93be7
   ```

   Ez a Cloud Functiont, a biztonsági szabályokat és a szükséges indexet
   (`tasks` kollekciócsoport: `reminderSent` + `remindAt`) is feltölti.
