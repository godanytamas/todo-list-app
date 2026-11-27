# Firebase beállítása

Az app Firebase Authenticationt (email + jelszó) és Cloud Firestore-t használ.
Amíg nincs beállítva, induláskor egy „A Firebase nincs beállítva” képernyő
jelenik meg.

## 1. Firebase projekt létrehozása

1. Nyisd meg a [Firebase konzolt](https://console.firebase.google.com/), és
   hozz létre egy új projektet (pl. `alpha-todo`).
2. **Authentication → Sign-in method**: kapcsold be az **Email/Password**
   szolgáltatót.
3. **Firestore Database → Create database**: válassz régiót (pl.
   `europe-west3`), indítsd **production** módban (a szabályokat a 4. lépés
   tölti fel).
4. Opcionális: **Authentication → Templates** alatt magyarítsd az
   email-sablonokat (megerősítés, jelszó-visszaállítás, email-cím csere).

## 2. Eszközök telepítése

```bash
npm install -g firebase-tools      # Firebase CLI
firebase login
dart pub global activate flutterfire_cli
```

> **`flutterfire: command not found`?** A `dart pub global` a
> `~/.pub-cache/bin` mappába telepít, ezt add hozzá a PATH-hoz:
>
> ```bash
> echo 'export PATH="$PATH:$HOME/.pub-cache/bin"' >> ~/.zshrc && source ~/.zshrc
> ```
>
> Vagy futtasd így: `dart pub global run flutterfire_cli:flutterfire configure`.

## 3. Az app összekötése a projekttel

A projekt gyökerében:

```bash
flutterfire configure \
  --project=<firebase-projekt-azonosító> \
  --platforms=macos,ios,android,windows,web
```

A parancs:

- felülírja a `lib/firebase_options.dart` helyőrzőt a valódi adatokkal,
- regisztrálja az appokat (bundle ID: `com.godanytamas.alphaToDo`,
  Android csomag: `com.godanytamas.alphaToDo`),
- elhelyezi a `google-services.json` és `GoogleService-Info.plist` fájlokat,
- kiegészíti a `firebase.json`-t.

> A bundle ID-t érdemes **a `flutterfire configure` előtt** véglegesre
> cserélni, ha a saját domainedet szeretnéd használni (Xcode: Runner →
> General → Bundle Identifier; Android: `android/app/build.gradle.kts`
> `applicationId`).

A generált fájlok nem titkosak, verziókezelőbe tehetők; a hozzáférést a
Firestore szabályok és az Auth védik.

## 4. Biztonsági szabályok feltöltése

```bash
firebase use <firebase-projekt-azonosító>
firebase deploy --only firestore:rules,firestore:indexes
```

A szabályok ([`firestore.rules`](../firestore.rules)) minden felhasználónak
csak a saját `users/{uid}` ágához adnak hozzáférést. Összetett index nem
kell: az app csak egymezős szűrőket használ.

## 5. Platform-specifikus lépések

### macOS

- A hálózati hozzáférés (`com.apple.security.network.client`) már be van
  kapcsolva a `macos/Runner/*.entitlements` fájlokban.
- A Firebase Auth a kulcskarikában tárolja a bejelentkezést, ezért
  **Keychain Sharing** kell: Xcode-ban nyisd meg a
  `macos/Runner.xcworkspace`-t → Runner target → *Signing & Capabilities* →
  válaszd ki a fejlesztői csapatodat (Team), majd *+ Capability* →
  **Keychain Sharing**. Ehhez Apple fejlesztői fiók (az ingyenes is jó)
  szükséges.

### iOS

- Minimum iOS 15 (már beállítva). Xcode-ban válaszd ki a Team-et a
  *Signing & Capabilities* fülön.

### Android

- A `flutterfire configure` hozzáadja a `google-services` Gradle plugint.
- A jelszó-visszaállító és email-megerősítő linkek böngészőben nyílnak,
  külön beállítás nem kell.

### Web / Windows

- A `flutterfire configure` ezekhez is generál beállítást, ha a
  `--platforms` listában szerepelnek.
- Weben az **Authentication → Settings → Authorized domains** listába vedd
  fel a domaint, ahonnan az app fut (a `localhost` alapból benne van).

## Hibaelhárítás

| Tünet | Megoldás |
| --- | --- |
| „A Firebase nincs beállítva” képernyő | Futtasd a `flutterfire configure`-t. |
| `permission-denied` Firestore hiba | Töltsd fel a szabályokat (4. lépés). |
| macOS-en `keychain error` bejelentkezéskor | Kapcsold be a Keychain Sharinget (5. lépés). |
| Nem érkezik email | Nézd meg a spam mappát; az Auth sablonokat a konzolon ellenőrizd. |
