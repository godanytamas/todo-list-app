# Előfizetés: Free, Pro és Team csomag

Állapot: 2026-12-07. Fizetés: Paddle Billing (csak weben/Windowson). Az
előfizetést egy védett HTTPS végponttal kézzel is lehet kezelni (lásd lent).
Az e-mail küldés (SMTP csere) még nincs bekötve.

## Csomagok és korlátok

A korlátok egyetlen táblázatban vannak, három helyen tükrözve:

| hol | fájl |
| --- | --- |
| app | `lib/features/subscription/domain/tier.dart` (`TierLimits`) |
| szerver | `functions/tiers.js` |
| szabályok | `firestore.rules` (3 projekt), `storage.rules` (méret, kvóta) |

| | Free | Pro | Team |
| --- | --- | --- | --- |
| saját projekt | 3 (a többi csak olvasható) | korlátlan | korlátlan |
| fájlcsatolás | nincs | 5 GB, 25 MB/fájl | 20 GB, 50 MB/fájl |
| vendég (összes projektben) | 0 | 3 | korlátlan |
| élő jegyzetszerkesztés | nincs (szerkesztési zár) | van | van |
| időkimutatás export (vágólap, CSV, PDF) | nincs | van | van |
| jegyzetzár kulcsszinkron (iCloud, KMS letét) | nincs | van | van |
| privát jegyzet közös projektben | nincs | nincs | van |
| release-ek és roadmap (a projekt tulajdonosáé dönt) | nincs | van | van |
| tevékenységnapló megőrzése | 30 nap | 90 nap | 365 nap |
| ár | 0 | €2.99/hó, €24.99/év | €4.99/fő/hó, €49.99/fő/év, min. 2 hely |

A Team tárhely a csapat közös kvótája: 20 GB × helyek száma (legalább 2).

Mindkét csomagban: feladatok, jegyzetek, offline mód, push emlékeztetők,
időkövetés, részvétel mások megosztott projektjeiben.

Új csomag (pl. Business) felvétele: új sor a három táblázatban, és a
szabályokban a `['pro', 'team']` listák bővítése.

## Adatmodell

`subscriptions/{uid}` (az app csak olvassa, csak a Cloud Functions írja):

- `tier`: `free` | `pro` | `team`
- `tierUntil`: Timestamp, eddig érvényes (null = lejárat nélkül). Lejárat
  után a csomag azonnal free-nek számít (app, szabályok, függvények), és az
  óránkénti `expireSubscriptions` a dokumentumot is visszaállítja.
- `source`: `trial` | `manual` | `paddle`
- Paddle: `paddleCustomerId`, `paddleSubscriptionId`, `paddleStatus`,
  `paddlePriceId`, `cancelAtPeriodEnd`, `currentPeriodEnd`, `paddleEventAt`
- `trialUsed`, `trialUntil`, `trialStartedAt`: a 14 napos próba (egyszer)
- `storageBytes`: a kvótájába számító csatolmányok összmérete
- `ownedProjects`: saját projektek száma (a 3-as korlát szabályához)

A projekteken a szerver tükrözi a tulajdonos csomagját: `ownerTier`,
`ownerTierUntil`, és free csomagban a 3 fölötti projekteken `readOnly: true`
(a legutóbb módosított 3 aktív projekt marad írható). Semmi nem törlődik;
visszaváltáskor (Pro) a jelzés lekerül. Csak olvasható projektben nem lehet
feladatot/jegyzetet létrehozni, módosítani, törölni; a tulajdonos
archiválhatja vagy törölheti a projektet.

Csatolmány: a fájl a feltöltő ágán van (`users/{uid}/tasks/{taskId}/…`), de
a `customMetadata.billTo` szerint a projekt tulajdonosának kvótájába számít
(gyors listán a feltöltőébe). A Storage szabály a fizetős csomagot, a
fájlméretet és a kvótát nézi; az `onAttachmentUploaded` függvény
ellenőrzi a `billTo`-t, növeli a `storageBytes`-t, és szabálysértésnél
törli a fájlt. Az `onAttachmentDeleted` csökkenti.

Élő szerkesztés: a Realtime Database `noteAccess/{noteId}/{uid}` értéke
`true`, ha a projekt tulajdonosa fizetős (teljes élő szerkesztés), egyébként
`"lock"` (csak a szerkesztési zár: egyszerre egy ember szerkeszt).

## Függvények

- `adminSubscription` (HTTPS, `ADMIN_API_KEY` titokkal védve): kézi
  aktiválás, hosszabbítás, lemondás, állapot.
- `startTrial` (callable): 14 napos Pro próba.
- `createCheckout`, `paddlePortal` (callable), `paddleWebhook` (HTTPS):
  Paddle fizetés, portál, webhook.
- `onSubscriptionWritten`: csomagváltáskor a projektek és az élő
  hozzáférés frissítése (`applyTier`).
- `expireSubscriptions` (óránként): lejártak visszaállítása free-re.
- `onProjectCreated` / `onProjectDeleted`: tükrözés és számláló.
- `onAttachmentUploaded` / `onAttachmentDeleted`: tárhelyszámláló.
- Módosult: `inviteToProject` (vendégkorlát), `escrowNoteKey` (Pro),
  `syncNoteLiveAccess` / `joinLiveNote` (élő vagy zár).

## A kézi végpont használata

Kulcs beállítása (egyszer, majd deploy):

```sh
openssl rand -hex 32          # ezt másold ki, ez lesz a kulcs
npx -y firebase-tools@13.29.1 functions:secrets:set ADMIN_API_KEY --project todo-list-app-93be7
```

Végpont: `https://europe-west1-todo-list-app-93be7.cloudfunctions.net/adminSubscription`

```sh
KEY='a-te-kulcsod'
URL='https://europe-west1-todo-list-app-93be7.cloudfunctions.net/adminSubscription'

# Pro aktiválása 30 napra (days nélkül is 30)
curl -X POST "$URL" -H "x-admin-key: $KEY" -H 'Content-Type: application/json' \
  -d '{"email":"valaki@pelda.hu","action":"activate","tier":"pro","days":30}'

# adott dátumig, vagy lejárat nélkül
  -d '{"email":"valaki@pelda.hu","action":"activate","tier":"pro","until":"2027-12-31"}'
  -d '{"email":"valaki@pelda.hu","action":"activate","tier":"pro","forever":true}'

# hosszabbítás (a jelenlegi lejárattól, vagy ha lejárt, mostantól)
  -d '{"email":"valaki@pelda.hu","action":"extend","days":365}'

# lemondás (azonnal free; a projektek nem törlődnek)
  -d '{"email":"valaki@pelda.hu","action":"cancel"}'

# állapot
  -d '{"email":"valaki@pelda.hu","action":"status"}'

# a próba újra elérhetővé tétele
  -d '{"email":"valaki@pelda.hu","action":"resetTrial"}'

# minden felhasználó újraellenőrzése (első telepítés után egyszer)
  -d '{"action":"syncAll"}'
```

Az `email` helyett `uid` is megadható. A válasz a végállapot, pl.
`{"ok":true,"subscription":{"tier":"pro","tierUntil":"2027-01-06T…","storageBytes":0,…}}`.

## Paddle

Folyamat:

1. Az app (web/Windows/Linux, Beállítások → Előfizetés) a `createCheckout`
   függvényt hívja `pro.monthly` vagy `pro.yearly` tervvel.
2. A függvény megkeresi vagy létrehozza a felhasználó Paddle ügyfelét
   (e-mail alapján), és tranzakciót készít `custom_data: {uid}`-dal. A
   válasz a fizetési link: `https://<app>/pay.html?_ptxn=txn_…`.
3. A `web/pay.html` (Paddle.js) megnyitja a fizetést, siker után visszavisz
   az app előfizetés oldalára.
4. A Paddle webhookot küld a `paddleWebhook` végpontra (aláírás:
   `Paddle-Signature`, HMAC-SHA256). `active` / `trialing` / `past_due` →
   Pro a számlázási időszak végéig + 2 nap; `canceled` / `paused` → free. A
   régebbi eseményt nem írja rá az újabbra.
5. „Előfizetés kezelése” → `paddlePortal` → Paddle ügyfélportál (kártya,
   számlák, lemondás). Lemondás után az időszak végéig Pro marad.

A kézi `adminSubscription` `cancel` nem mondja le a Paddle előfizetést (azt a
Paddle felületén kell); a következő Paddle esemény felülírja.

### Beállítás (először sandboxban)

1. Paddle (sandbox: sandbox-vendors.paddle.com): Catalog → termék „Alpha
   Plus Pro”, két ár: havi és éves (pl. €2.99 / €24.99, ismétlődő). Jegyezd
   fel a két `pri_…` azonosítót.
2. Checkout → Checkout settings → Default payment link:
   `https://todo-list-app-93be7.web.app/pay.html` (élesben a domaint a Paddle
   jóváhagyja).
3. Developer tools → Authentication: API kulcs (`pdl_…`, jogosultság:
   customers, transactions, customer portal sessions írás/olvasás) és egy
   kliens token (`test_…`). A kliens tokent írd be a `web/pay.html`
   `PADDLE_CLIENT_TOKEN` sorába (élesben a `PADDLE_ENVIRONMENT` is
   `production` legyen).
4. Developer tools → Notifications: új cél, URL
   `https://europe-west1-todo-list-app-93be7.cloudfunctions.net/paddleWebhook`,
   események: `subscription.*`. A titkos kulcsát (`pdl_ntfset_…`) jegyezd fel.
5. Titkok és paraméterek:

```sh
npx -y firebase-tools@13.29.1 functions:secrets:set PADDLE_API_KEY --project todo-list-app-93be7
npx -y firebase-tools@13.29.1 functions:secrets:set PADDLE_WEBHOOK_SECRET --project todo-list-app-93be7
```

`functions/.env` (nem titok, mehet a repóba):

```
PADDLE_ENV=sandbox
PADDLE_PRICE_PRO_MONTHLY=pri_...
PADDLE_PRICE_PRO_YEARLY=pri_...
PADDLE_PRICE_TEAM_MONTHLY=pri_...   # €4.99 / fő / hó
PADDLE_PRICE_TEAM_YEARLY=pri_...    # €49.99 / fő / év
```

6. Deploy: `functions` és `hosting` (a `pay.html` miatt `flutter build web`
   után).
7. Teszt: sandbox kártya `4242 4242 4242 4242`, bármilyen jövőbeli lejárat,
   CVC `100`.

Élesítés: éles Paddle fiókban ugyanez (új árak, API kulcs, webhook titok,
`live_…` kliens token), `PADDLE_ENV=production`.

## Team csomag

Adatmodell:

- `teams/{teamId}`: `name`, `ownerId`, `members[]`, `roles{uid: owner|admin|member}`,
  `memberInfo{uid:{name,email}}`, `seats` (fizetett helyek: a tulajdonos
  állítja, legalább 2, és legalább a tagok + függő meghívók száma),
  `tier`/`tierUntil`, `storageBytes`, `quotaFull`, `unpaidSince`, `paddle*`.
  A tagok olvassák, csak a Cloud Functions írja.
- `teamInvites/{id}`: `teamId`, `teamName`, `email`, `invitedByName`,
  `status`. A függő meghívó helyet foglal. Regisztrálatlan e-mailnél a
  regisztrációkor automatikusan csatlakozik (`onUserCreatedJoinTeams`).
- Egy felhasználó több csapatnak is tagja lehet. A `subscriptions/{uid}`
  dokumentumra a szerver tükrözi: `teams{teamId: szerepkör}` és a legjobb
  fizetett csapat `teamTier`/`teamTierUntil` mezőjét. Ez utóbbi csak
  fiókszintű funkciókhoz számít (kulcsszinkron, időexport).
- **A saját csomag és a csapat külön kezelendő.** A személyes projektekre
  mindig a saját csomag érvényes (projektkorlát, vendégek, feltöltés), a
  csapatprojektekre a csapaté (`projects.ownerTier` = `team`, ha a csapat
  fizet). A csapattagság nem mondja le és nem helyettesíti a saját Pro-t;
  a Team megvásárlásakor az app figyelmeztet a dupla fizetésre.
- Csapatprojekt: `projects/{id}.teamId`. Létrehozni csak fizetett csapatban
  lehet. A személyes projekt (teamId nélkül) a csapat elől rejtve marad.
- Nem fizető csapat (lemondás, lejárt kártya): a Paddle `past_due`
  időszaka + 2 nap türelmi idő, utána a csapatprojektek `readOnly`, a tagok
  a saját csomagjukra esnek vissza. 80 nap után értesítés, 90 nap után a
  csapat fájljai törlődnek (`cleanupUnpaidStorage`). Ugyanez a Pro → Free
  váltásnál a saját fájlokra.
- Vendégkorlát: a személyes projektek vendégei a saját csomag szerint
  (Free 0, Pro 3); a korlát fölöttiek `projects.readOnlyMembers` listába
  kerülnek (nekik csak olvasható), semmi nem törlődik.
- Privát jegyzet: `notes/{id}.private == true`, `access == [szerző]`. Csak
  fizetett csapatprojektben.

Szerepkörök: a tulajdonos mindent tehet (szerepkör, helyek, előfizetés,
átadás, megszüntetés); az admin meghív, tagot távolít el (adminot nem),
átnevez; a tag kiléphet. A tulajdonos csak a tulajdonjog átadása után léphet
ki (`owner-must-transfer`), vagy megszüntetheti a csapatot. Eltávolításkor
(kilépéskor) a távozó csapatprojektjeit és privát jegyzeteit az átvevő kapja;
a csapatprojektek a csapatnál maradnak, a személyesek a felhasználónál.

Függvények: `createTeam`, `inviteToTeam` (helykorlát: `seats-full`),
`revokeTeamInvite`, `respondToTeamInvite`, `onUserCreatedJoinTeams`,
`removeTeamMember`, `transferTeamOwnership`, `setTeamRole`, `setTeamSeats`,
`renameTeam`, `deleteTeam`, `onTeamWritten`, `changePlan` (havi ↔ éves,
Team → saját Pro, arányos jóváírással), `deleteAccount` (élő előfizetésnél
`cancel-subscription-first`), `cleanupUnpaidStorage` (naponta 04:00),
`cleanupActivity` (naponta 03:30).

Paddle: a Team ár helyenkénti. A fizetést a tulajdonos indítja, a mennyiség
a beállított helyszám. Helyszám-változáskor a szerver azonnal, arányosan
(`prorated_immediately`) módosítja a mennyiséget. Próba: csak az kaphat, aki
még sosem volt Pro (`proEver`) és nem használta el a próbát.

Kézi kezelés a végponton (`teamId`, vagy a tulajdonos e-mailje):

```sh
curl -X POST "$URL" -H "x-admin-key: $KEY" -H 'Content-Type: application/json' \
  -d '{"action":"activate","team":true,"teamId":"<id>","email":"tulajdonos@pelda.hu","days":30}'
# extend / cancel / status ugyanígy, "team": true mellett
```

Tesztelési táblázat: az összes eset a „Alpha Plus – előfizetési esetek”
táblázatban (artifact).

## Platformok

iOS, Android és macOS (áruházas) appban nincs ár és vásárlási link: csak
semleges „Pro funkció” üzenet. Weben, Windowson és Linuxon az Előfizetés
oldalon havi és éves gomb (Paddle fizetés), illetve fizetős Paddle
előfizetésnél „Előfizetés kezelése” (portál) van. A 14 napos próba mindenhol
indítható (nincs benne vásárlás).

## Telepítés

```sh
flutter pub get        # új csomag: pdf (PDF export)
npx -y firebase-tools@13.29.1 deploy --only functions,firestore:rules,firestore:indexes,storage,database --project todo-list-app-93be7
# utána egyszer: {"action":"syncAll"} a végponton
```

A `onAttachmentUploaded` / `onAttachmentDeleted` a Storage bucket régiójában
(us-east1) fut, mert a függvénynek a bucket régiójában kell lennie.
