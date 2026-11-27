# firebase_kit – újrafelhasználható Firebase könyvtár

Helye: [`packages/firebase_kit`](../packages/firebase_kit). Minden
Firebase hívás itt van; a csomag nem ismeri az app modelljeit, ezért más
projektben is használható (path vagy git függőségként).

```yaml
dependencies:
  firebase_kit:
    path: packages/firebase_kit
```

## API

### `FirebaseKit.initialize({options, offlinePersistence = true})`

Egyszeri inicializálás, a Firestore offline gyorsítótárával.

### `AuthService`

| Metódus | Leírás |
| --- | --- |
| `userChanges()` | `Stream<AuthUser?>`: be/kijelentkezés és profilváltozás |
| `register(email, password, displayName)` | regisztráció + megerősítő email |
| `signIn(email, password)` | bejelentkezés |
| `sendPasswordResetEmail(email)` | elfelejtett jelszó |
| `updateDisplayName(name)` | név módosítása |
| `updatePassword(currentPassword, newPassword)` | jelszócsere újrahitelesítéssel |
| `requestEmailChange(currentPassword, newEmail)` | email-csere: megerősítő levél az új címre, csak jóváhagyás után vált |
| `resendEmailVerification()`, `reloadUser()`, `signOut()` | |

Minden hiba `AuthFailure`-ként érkezik (`AuthFailureCode` enum), így a
hívónak nem kell a Firebase kivételeit ismernie.

### `UserScopedStore(uid)`

A felhasználó `users/{uid}` ága. `collection<T>(name, fromFirestore,
toFirestore)` típusos kollekciót ad.

### `TypedCollection<T>`

`watchAll({query})`, `watch(id)`, `getAll`, `get`, `set`, `add`,
`update`, `delete`, `deleteWhere(query)`, `newId()`.

### `FirestoreConverters`

`Timestamp` ⇄ `DateTime`, listák biztonságos olvasása, `serverTimestamp`.

## Tesztek

A csomag tesztjei a `fake_cloud_firestore`-ral futnak, valódi Firebase
nélkül: `cd packages/firebase_kit && flutter test`.
