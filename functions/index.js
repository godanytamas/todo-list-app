/**
 * Alpha Plus – emlékeztetők kiküldése push értesítésként.
 *
 * Percenként lefut: megkeresi azokat a feladatokat (bármely felhasználónál),
 * amelyek `remindAt` ideje elérkezett és még nem küldtük ki, majd
 *  1. bejegyzést ír a felhasználó értesítései közé
 *     (users/{uid}/notifications) – így minden eszközön a listában látszik;
 *  2. push értesítést küld a felhasználó összes eszközére
 *     (users/{uid}/devices/{token});
 *  3. a feladatot kiküldöttnek jelöli (reminderSent = true).
 *
 * A régen lejárt emlékeztetőket (pl. egy múltbeli feladat utólagos
 * szerkesztése után) nem küldjük ki, csak kiküldöttnek jelöljük.
 */
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const crypto = require("crypto");
const { defineSecret } = require("firebase-functions/params");
const nodemailer = require("nodemailer");
const { KeyManagementServiceClient } = require("@google-cloud/kms");

/**
 * A mappakulcsok letétjét védő Cloud KMS kulcs. Alapértelmezés:
 *   projects/<projekt>/locations/europe-west1/keyRings/alpha-plus/cryptoKeys/folder-keys
 */
function kmsKeyName() {
  const project = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
  return process.env.FOLDER_KMS_KEY ||
    `projects/${project}/locations/europe-west1/keyRings/alpha-plus/cryptoKeys/folder-keys`;
}

let kmsClient;
function kms() {
  if (!kmsClient) kmsClient = new KeyManagementServiceClient();
  return kmsClient;
}

/** A KMS-sel lezárt kulcs a felhasználóhoz és a mappához kötve (AAD). */
function kmsAad(uid, listId) {
  return Buffer.from(`alpha-plus:${uid}:${listId}`);
}

/**
 * Az e-mail küldés SMTP elérése titokként, pl. Gmailnél:
 *   smtps://cimed%40gmail.com:ALKALMAZASJELSZO@smtp.gmail.com:465
 * Beállítás: firebase functions:secrets:set SMTP_URI
 */
const SMTP_URI = defineSecret("SMTP_URI");

/** E-mail küldése az SMTP_URI titokban megadott fiókkal. */
async function sendMail({ to, subject, text }) {
  const transport = nodemailer.createTransport(SMTP_URI.value());
  const from = decodeURIComponent(new URL(SMTP_URI.value()).username);
  await transport.sendMail({ from: `Alpha Plus <${from}>`, to, subject, text });
}
const { logger } = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

/** Ennél régebbi esedékes emlékeztetőt már nem küldünk ki. */
const MAX_LATENESS_MS = 15 * 60 * 1000;

/** Az értesítés szövege a felhasználó nyelvén (profil: `locale`). */
function texts(locale, task) {
  const hu = (locale || "hu").startsWith("hu");
  return {
    title: hu ? "Emlékeztető" : "Reminder",
    body: task.title || (hu ? "Feladat" : "Task"),
  };
}

/**
 * Push értesítés a felhasználó összes eszközére. Az érvénytelen tokeneket
 * törli. Eszközönkénti eredményt ad vissza (naplózáshoz).
 */
async function pushToUser(userRef, { title, body, data }) {
  const devices = await userRef.collection("devices").get();
  const tokens = devices.docs.map((d) => d.id);
  if (tokens.length === 0) return { sent: 0, failed: 0, results: [] };
  const res = await admin.messaging().sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: data || {},
    apns: { payload: { aps: { sound: "default" } } },
    android: { priority: "high", notification: { sound: "default" } },
  });
  // Érvénytelen tokenek törlése (pl. törölt app, kijelentkezett eszköz).
  await Promise.all(
    res.responses.map((r, i) => {
      const code = r.error && r.error.code;
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        return devices.docs[i].ref.delete();
      }
      return null;
    }),
  );
  return {
    sent: res.successCount,
    failed: res.failureCount,
    // Eszközönként: platform és hibakód (pl. APNs beállítási hiba).
    results: res.responses.map((r, i) => ({
      platform: devices.docs[i].get("platform") || "?",
      ok: r.success,
      error: r.error ? `${r.error.code}: ${r.error.message}` : null,
    })),
  };
}

exports.sendDueReminders = onSchedule(
  { schedule: "every 1 minutes", timeZone: "Europe/Budapest", region: "europe-west1" },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const due = await db
      .collectionGroup("tasks")
      .where("reminderSent", "==", false)
      .where("remindAt", "<=", now)
      .limit(200)
      .get();
    if (due.empty) return;

    for (const doc of due.docs) {
      const task = doc.data();
      const userRef = doc.ref.parent.parent; // users/{uid}
      if (!userRef) continue;
      const remindAtMs = task.remindAt.toMillis();
      const late = now.toMillis() - remindAtMs > MAX_LATENESS_MS;
      // Tranzakcióban jelöljük kiküldöttnek, és megjegyezzük, melyik
      // időpontra ment ki: ugyanarra az időpontra soha nem küldünk újra,
      // akkor sem, ha egy kliens visszaállítja a reminderSent mezőt, vagy
      // két futás átfedi egymást.
      const claimed = await db.runTransaction(async (tx) => {
        const fresh = await tx.get(doc.ref);
        const d = fresh.data();
        if (!d || d.reminderSent !== false) return false;
        const sentFor = d.reminderSentFor && d.reminderSentFor.toMillis();
        tx.update(doc.ref, { reminderSent: true, reminderSentFor: d.remindAt });
        return sentFor !== (d.remindAt && d.remindAt.toMillis());
      });
      if (!claimed || late || task.isDone) continue;

      const profile = (await userRef.get()).data() || {};
      const { title, body } = texts(profile.locale, task);
      await userRef.collection("notifications").add({
        title,
        body,
        taskId: doc.id,
        // Ismétlődő feladatnál visszatérő, egyébként ütemezett emlékeztető.
        kind: task.recurrence ? "recurring" : "scheduled",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });

      const res = await pushToUser(userRef, { title, body, data: { taskId: doc.id } });
      logger.info(`Emlékeztető kiküldve: ${userRef.id}/${doc.id}`, res);
    }
  },
);

/**
 * Kézzel kiküldött rendszerüzenet: a Firebase konzolban a `broadcasts`
 * kollekcióba új dokumentumot kell felvenni:
 *   title, body        – magyar szöveg (kötelező)
 *   titleEn, bodyEn    – angol szöveg (nem kötelező; ha nincs, a magyar megy)
 * Minden felhasználó értesítései közé bekerül (rendszer típussal), és push
 * értesítést kap minden eszközére. A végén a dokumentumba bekerül a
 * `sentAt` és a címzettek száma. Az apptól ide írni nem lehet (szabályok).
 */
exports.sendBroadcast = onDocumentCreated(
  { document: "broadcasts/{id}", region: "europe-west1" },
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const msg = snap.data();
    if (!msg.title || msg.sentAt) return;
    const users = await db.collection("users").listDocuments();
    let delivered = 0;
    for (const userRef of users) {
      const profile = (await userRef.get()).data() || {};
      const hu = (profile.locale || "hu").startsWith("hu");
      const title = (!hu && msg.titleEn) || msg.title;
      const body = (!hu && msg.bodyEn) || msg.body || "";
      await userRef.collection("notifications").add({
        title,
        body,
        taskId: null,
        kind: "system",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });
      const res = await pushToUser(userRef, { title, body, data: { kind: "system" } });
      delivered += res.sent;
    }
    await snap.ref.update({
      sentAt: admin.firestore.FieldValue.serverTimestamp(),
      users: users.length,
      devices: delivered,
    });
    logger.info(`Rendszerüzenet kiküldve: ${snap.id}`, { users: users.length, devices: delivered });
  },
);

// ---------------------------------------------------------------------------
// Zárolt mappa: elfelejtett jelszó visszaállítása e-mailben kapott kóddal.
//
// Az e-mailt a függvény maga küldi SMTP-n (SMTP_URI titok). A kódok
// lenyomata a `folderResets` kollekcióban van, ezt az app nem olvashatja.
// ---------------------------------------------------------------------------

const RESET_TTL_MS = 15 * 60 * 1000;
const RESET_MAX_ATTEMPTS = 5;

function resetHash(uid, listId, code) {
  return crypto.createHash("sha256").update(`${uid}:${listId}:${code}`).digest("hex");
}

function maskEmail(email) {
  const [name, domain] = email.split("@");
  if (!domain) return email;
  return `${name.slice(0, 2)}${"*".repeat(Math.max(1, name.length - 2))}@${domain}`;
}

async function lockedList(uid, listId) {
  if (typeof listId !== "string" || !listId || listId.includes("/")) {
    throw new HttpsError("invalid-argument", "listId");
  }
  const ref = db.doc(`users/${uid}/lists/${listId}`);
  const snap = await ref.get();
  if (!snap.exists || !snap.get("lock")) {
    throw new HttpsError("failed-precondition", "not-locked");
  }
  return { ref, snap };
}

exports.requestFolderReset = onCall({ region: "europe-west1", secrets: [SMTP_URI] }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  const email = req.auth.token.email;
  if (!email) throw new HttpsError("failed-precondition", "no-email");
  const { snap } = await lockedList(uid, req.data && req.data.listId);
  const listId = snap.id;

  const code = String(crypto.randomInt(0, 1000000)).padStart(6, "0");
  await db.doc(`folderResets/${uid}_${listId}`).set({
    hash: resetHash(uid, listId, code),
    expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() + RESET_TTL_MS),
    attempts: 0,
  });

  const profile = (await db.doc(`users/${uid}`).get()).data() || {};
  const hu = (profile.locale || "hu").startsWith("hu");
  const folder = snap.get("name") || "";
  const subject = hu ? "Alpha Plus – mappa jelszó visszaállítása" : "Alpha Plus – reset folder password";
  const text = hu
    ? `A(z) „${folder}” mappa jelszavának visszaállító kódja: ${code}\n\nA kód 15 percig érvényes. Ha nem te kérted, hagyd figyelmen kívül ezt a levelet.`
    : `Your code to reset the password of the "${folder}" folder: ${code}\n\nThe code is valid for 15 minutes. If you didn't ask for it, ignore this email.`;
  try {
    await sendMail({ to: email, subject, text });
  } catch (e) {
    logger.error("E-mail küldési hiba", { error: `${e.message}` });
    await db.doc(`folderResets/${uid}_${listId}`).delete();
    throw new HttpsError("unavailable", "mail-failed");
  }
  logger.info(`Mappa jelszó visszaállító kód kiküldve: ${uid}/${listId}`);
  return { email: maskEmail(email) };
});

exports.confirmFolderReset = onCall({ region: "europe-west1" }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  const data = req.data || {};
  const { snap } = await lockedList(uid, data.listId);
  const listId = snap.id;
  const resetRef = db.doc(`folderResets/${uid}_${listId}`);
  const ok = await db.runTransaction(async (tx) => {
    const r = await tx.get(resetRef);
    const d = r.data();
    if (!d || d.expiresAt.toMillis() < Date.now()) {
      throw new HttpsError("deadline-exceeded", "expired");
    }
    if (d.attempts >= RESET_MAX_ATTEMPTS) {
      throw new HttpsError("resource-exhausted", "too-many-attempts");
    }
    if (d.hash !== resetHash(uid, listId, String(data.code || "").trim())) {
      tx.update(resetRef, { attempts: d.attempts + 1 });
      return false;
    }
    tx.delete(resetRef);
    return true;
  });
  if (!ok) throw new HttpsError("permission-denied", "wrong-code");

  // A letétbe helyezett mappakulcs visszafejtése (régi, titkosítás nélküli
  // zárnál nincs letét).
  const escrow = await db.doc(`folderKeys/${uid}_${listId}`).get();
  if (!escrow.exists) return { key: null };
  const [res] = await kms().decrypt({
    name: kmsKeyName(),
    ciphertext: Buffer.from(escrow.get("wrapped"), "base64"),
    additionalAuthenticatedData: kmsAad(uid, listId),
  });
  logger.info(`Mappakulcs visszaadva visszaállításhoz: ${uid}/${listId}`);
  return { key: Buffer.from(res.plaintext).toString("base64") };
});

/**
 * A mappakulcs letétbe helyezése: Cloud KMS-sel lezárva a `folderKeys`
 * kollekcióba kerül (az app nem olvashatja). Null kulccsal törlés.
 */
exports.escrowFolderKey = onCall({ region: "europe-west1" }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  const data = req.data || {};
  const listId = data.listId;
  if (typeof listId !== "string" || !listId || listId.includes("/")) {
    throw new HttpsError("invalid-argument", "listId");
  }
  const ref = db.doc(`folderKeys/${uid}_${listId}`);
  if (data.key == null) {
    await ref.delete();
    return { ok: true };
  }
  const key = Buffer.from(String(data.key), "base64");
  if (key.length !== 32) throw new HttpsError("invalid-argument", "key");
  const list = await db.doc(`users/${uid}/lists/${listId}`).get();
  if (!list.exists) throw new HttpsError("not-found", "list");
  const [res] = await kms().encrypt({
    name: kmsKeyName(),
    plaintext: key,
    additionalAuthenticatedData: kmsAad(uid, listId),
  });
  await ref.set({
    wrapped: Buffer.from(res.ciphertext).toString("base64"),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  return { ok: true };
});
