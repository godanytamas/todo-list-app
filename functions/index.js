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
const {
  onDocumentCreated,
  onDocumentWritten,
  onDocumentDeleted,
} = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const crypto = require("crypto");
const { defineSecret } = require("firebase-functions/params");
const nodemailer = require("nodemailer");
const { KeyManagementServiceClient } = require("@google-cloud/kms");

/**
 * A jegyzetkulcsok letétjét védő Cloud KMS kulcs (a neve a korábbi
 * beállítás miatt maradt folder-keys). Alapértelmezés:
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

/**
 * A KMS-sel lezárt kulcs a jegyzethez kötve (AAD). A jegyzet a projekt
 * minden tagjáé, ezért nem kötjük felhasználóhoz.
 */
function kmsAad(noteId) {
  return Buffer.from(`alpha-plus:note:${noteId}`);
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
const { FieldValue, Timestamp } = require("firebase-admin/firestore");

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
    const now = Timestamp.now();
    const due = await db
      .collection("tasks")
      .where("reminderSent", "==", false)
      .where("remindAt", "<=", now)
      .limit(200)
      .get();
    if (due.empty) return;

    for (const doc of due.docs) {
      const task = doc.data();
      // A feladat minden résztvevője (megosztott projektben a tagok).
      const uids = Array.isArray(task.access) ? task.access : [];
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

      for (const uid of uids) {
        const userRef = db.doc(`users/${uid}`);
        const profile = (await userRef.get()).data() || {};
        const { title, body } = texts(profile.locale, task);
        await userRef.collection("notifications").add({
          title,
          body,
          taskId: doc.id,
          // Ismétlődő feladatnál visszatérő, egyébként ütemezett emlékeztető.
          kind: task.recurrence ? "recurring" : "scheduled",
          createdAt: FieldValue.serverTimestamp(),
          read: false,
        });

        const res = await pushToUser(userRef, { title, body, data: { taskId: doc.id } });
        logger.info(`Emlékeztető kiküldve: ${uid}/${doc.id}`, res);
      }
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
        createdAt: FieldValue.serverTimestamp(),
        read: false,
      });
      const res = await pushToUser(userRef, { title, body, data: { kind: "system" } });
      delivered += res.sent;
    }
    await snap.ref.update({
      sentAt: FieldValue.serverTimestamp(),
      users: users.length,
      devices: delivered,
    });
    logger.info(`Rendszerüzenet kiküldve: ${snap.id}`, { users: users.length, devices: delivered });
  },
);

// ---------------------------------------------------------------------------
// Zárolt jegyzet: elfelejtett jelszó visszaállítása e-mailben kapott kóddal.
//
// Az e-mailt a függvény maga küldi SMTP-n (SMTP_URI titok). A kódok
// lenyomata a `noteResets` kollekcióban van, ezt az app nem olvashatja.
// ---------------------------------------------------------------------------

const RESET_TTL_MS = 15 * 60 * 1000;
const RESET_MAX_ATTEMPTS = 5;

function resetHash(uid, noteId, code) {
  return crypto.createHash("sha256").update(`${uid}:${noteId}:${code}`).digest("hex");
}

function maskEmail(email) {
  const [name, domain] = email.split("@");
  if (!domain) return email;
  return `${name.slice(0, 2)}${"*".repeat(Math.max(1, name.length - 2))}@${domain}`;
}

/** A jegyzet, ha a hívó hozzáfér (a projekt tagja). */
async function memberNote(uid, noteId) {
  if (typeof noteId !== "string" || !noteId || noteId.includes("/")) {
    throw new HttpsError("invalid-argument", "noteId");
  }
  const ref = db.doc(`notes/${noteId}`);
  const snap = await ref.get();
  const access = snap.exists ? snap.get("access") || [] : [];
  if (!access.includes(uid)) throw new HttpsError("not-found", "note");
  return { ref, snap };
}

async function lockedNote(uid, noteId) {
  const { ref, snap } = await memberNote(uid, noteId);
  if (!snap.get("lock")) {
    throw new HttpsError("failed-precondition", "not-locked");
  }
  return { ref, snap };
}

exports.requestNoteReset = onCall({ region: "europe-west1", secrets: [SMTP_URI] }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  const email = req.auth.token.email;
  if (!email) throw new HttpsError("failed-precondition", "no-email");
  const { snap } = await lockedNote(uid, req.data && req.data.noteId);
  const noteId = snap.id;

  const code = String(crypto.randomInt(0, 1000000)).padStart(6, "0");
  await db.doc(`noteResets/${uid}_${noteId}`).set({
    hash: resetHash(uid, noteId, code),
    expiresAt: Timestamp.fromMillis(Date.now() + RESET_TTL_MS),
    attempts: 0,
  });

  const profile = (await db.doc(`users/${uid}`).get()).data() || {};
  const hu = (profile.locale || "hu").startsWith("hu");
  const note = snap.get("title") || "";
  const subject = hu ? "Alpha Plus – jegyzet jelszó visszaállítása" : "Alpha Plus – reset note password";
  const text = hu
    ? `A(z) „${note}” jegyzet jelszavának visszaállító kódja: ${code}\n\nA kód 15 percig érvényes. Ha nem te kérted, hagyd figyelmen kívül ezt a levelet.`
    : `Your code to reset the password of the "${note}" note: ${code}\n\nThe code is valid for 15 minutes. If you didn't ask for it, ignore this email.`;
  try {
    await sendMail({ to: email, subject, text });
  } catch (e) {
    logger.error("E-mail küldési hiba", { error: `${e.message}` });
    await db.doc(`noteResets/${uid}_${noteId}`).delete();
    throw new HttpsError("unavailable", "mail-failed");
  }
  logger.info(`Jegyzet jelszó visszaállító kód kiküldve: ${uid}/${noteId}`);
  return { email: maskEmail(email) };
});

exports.confirmNoteReset = onCall({ region: "europe-west1" }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  const data = req.data || {};
  const { snap } = await lockedNote(uid, data.noteId);
  const noteId = snap.id;
  const resetRef = db.doc(`noteResets/${uid}_${noteId}`);
  const ok = await db.runTransaction(async (tx) => {
    const r = await tx.get(resetRef);
    const d = r.data();
    if (!d || d.expiresAt.toMillis() < Date.now()) {
      throw new HttpsError("deadline-exceeded", "expired");
    }
    if (d.attempts >= RESET_MAX_ATTEMPTS) {
      throw new HttpsError("resource-exhausted", "too-many-attempts");
    }
    if (d.hash !== resetHash(uid, noteId, String(data.code || "").trim())) {
      tx.update(resetRef, { attempts: d.attempts + 1 });
      return false;
    }
    tx.delete(resetRef);
    return true;
  });
  if (!ok) throw new HttpsError("permission-denied", "wrong-code");

  // A letétbe helyezett jegyzetkulcs visszafejtése.
  const escrow = await db.doc(`noteKeys/${noteId}`).get();
  if (!escrow.exists) return { key: null };
  const [res] = await kms().decrypt({
    name: kmsKeyName(),
    ciphertext: Buffer.from(escrow.get("wrapped"), "base64"),
    additionalAuthenticatedData: kmsAad(noteId),
  });
  logger.info(`Jegyzetkulcs visszaadva visszaállításhoz: ${uid}/${noteId}`);
  return { key: Buffer.from(res.plaintext).toString("base64") };
});

/**
 * A jegyzetkulcs letétbe helyezése: Cloud KMS-sel lezárva a `noteKeys`
 * kollekcióba kerül (az app nem olvashatja). Null kulccsal törlés.
 */
exports.escrowNoteKey = onCall({ region: "europe-west1" }, async (req) => {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  const data = req.data || {};
  const { snap: note } = await memberNote(uid, data.noteId);
  const noteId = note.id;
  const ref = db.doc(`noteKeys/${noteId}`);
  if (data.key == null) {
    await ref.delete();
    return { ok: true };
  }
  // Free csomagban a jegyzetzár csak egy eszközön él: nincs kulcsletét.
  if (!tiers.limitsOf(await tierOf(uid)).noteKeySync) {
    throw new HttpsError("permission-denied", "pro-required");
  }
  const key = Buffer.from(String(data.key), "base64");
  if (key.length !== 32) throw new HttpsError("invalid-argument", "key");
  const [res] = await kms().encrypt({
    name: kmsKeyName(),
    plaintext: key,
    additionalAuthenticatedData: kmsAad(noteId),
  });
  await ref.set({
    wrapped: Buffer.from(res.ciphertext).toString("base64"),
    updatedAt: FieldValue.serverTimestamp(),
  });
  return { ok: true };
});

// ---------------------------------------------------------------------------
// Projektek megosztása.
//
// A projekt tagjai a `projects/{id}.members` listában vannak (a nevük és
// e-mail címük a `memberInfo` térképben). A projekt feladatainak és
// jegyzeteinek `access` mezője ennek a másolata, ezt itt tartjuk karban.
// Meghívó: `invites/{id}` (projectId, projectName, email, ownerId,
// invitedBy, invitedByName, status: pending | accepted | declined | revoked).
// A meghívó linkje: <APP_URL>/invite/<id>.
// ---------------------------------------------------------------------------

function appUrl() {
  const project = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
  return (process.env.APP_URL || `https://${project}.web.app`).replace(/\/$/, "");
}

function requireUid(req) {
  const uid = req.auth && req.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "sign-in");
  return uid;
}

function cleanId(value, name) {
  if (typeof value !== "string" || !value || value.includes("/")) {
    throw new HttpsError("invalid-argument", name);
  }
  return value;
}

function normalizeEmail(value) {
  const email = String(value || "").trim().toLowerCase();
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) {
    throw new HttpsError("invalid-argument", "email");
  }
  return email;
}

/** A felhasználó megjelenített neve és e-mail címe. */
async function memberInfoOf(uid) {
  const [profileSnap, user] = await Promise.all([
    db.doc(`users/${uid}`).get(),
    admin.auth().getUser(uid).catch(() => null),
  ]);
  const p = profileSnap.data() || {};
  const hu = (p.locale || "hu").startsWith("hu");
  const parts = hu ? [p.lastName, p.firstName] : [p.firstName, p.lastName];
  const name = parts.filter((x) => x && String(x).trim()).join(" ") ||
    (user && user.displayName) || "";
  return { name, email: ((user && user.email) || "").toLowerCase(), locale: p.locale || null };
}

async function userByEmail(email) {
  try {
    return await admin.auth().getUserByEmail(email);
  } catch (e) {
    if (e.code === "auth/user-not-found") return null;
    throw e;
  }
}

/** A projekt feladatainak és jegyzeteinek `access` mezője = a tagok. */
async function syncAccess(projectId, members) {
  for (const name of ["tasks", "notes"]) {
    const snap = await db.collection(name).where("projectId", "==", projectId).get();
    // A privát jegyzet csak a szerzőjéé marad (Team funkció).
    const docs = snap.docs.filter((d) => d.get("private") !== true);
    for (let i = 0; i < docs.length; i += 400) {
      const batch = db.batch();
      for (const d of docs.slice(i, i + 400)) batch.update(d.ref, { access: members });
      await batch.commit();
    }
  }
}

/** A meghívóhoz tartozó értesítés(ek) törlése a meghívottnál. */
async function deleteInviteNotifications(uid, inviteId) {
  if (!uid) return;
  const snap = await db.collection(`users/${uid}/notifications`)
    .where("inviteId", "==", inviteId).get();
  await Promise.all(snap.docs.map((d) => d.ref.delete()));
}

/** Értesítés (listába és push) egy felhasználónak. */
async function notify(uid, { title, body, kind, inviteId = null, projectId = null, taskId = null }) {
  const userRef = db.doc(`users/${uid}`);
  await userRef.collection("notifications").add({
    title,
    body,
    taskId,
    kind,
    inviteId,
    projectId,
    createdAt: FieldValue.serverTimestamp(),
    read: false,
  });
  const data = { kind };
  if (inviteId) data.inviteId = inviteId;
  if (projectId) data.projectId = projectId;
  if (taskId) data.taskId = taskId;
  await pushToUser(userRef, { title, body, data }).catch((e) =>
    logger.warn("Push hiba", { error: `${e.message}` }));
}

async function ownedProject(uid, projectId) {
  const ref = db.doc(`projects/${cleanId(projectId, "projectId")}`);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError("not-found", "project");
  if (snap.get("ownerId") !== uid) throw new HttpsError("permission-denied", "not-owner");
  return { ref, snap };
}

function inviteMail({ hu, inviter, project, link, registered }) {
  const subject = hu
    ? `${inviter} meghívott az Alpha Plus „${project}” projektjébe`
    : `${inviter} invited you to the "${project}" project in Alpha Plus`;
  const action = registered
    ? (hu
      ? "A meghívót az alkalmazásban, az értesítéseid között vagy az alábbi linken fogadhatod el:"
      : "You can accept the invitation in the app under notifications, or with this link:")
    : (hu
      ? "A meghívó elfogadásához regisztrálj ezzel az e-mail címmel az alábbi linken:"
      : "To accept the invitation, sign up with this email address using this link:");
  const text = hu
    ? `Szia!\n\n${inviter} meghívott, hogy dolgozz vele együtt a(z) „${project}” projekten.\n\n${action}\n${link}\n\nHa nem számítottál erre a levélre, hagyd figyelmen kívül.`
    : `Hi!\n\n${inviter} invited you to collaborate on the "${project}" project.\n\n${action}\n${link}\n\nIf you weren't expecting this email, you can ignore it.`;
  return { subject, text };
}

/**
 * Meghívás e-mail címmel. Ha már van ilyen felhasználó, az appban is kap
 * értesítést. Ugyanarra a címre újra meghívva a függő meghívót küldi újra.
 */
/**
 * Vendégkorlát: a tulajdonos összes projektjében együtt legfeljebb ennyi
 * különböző vendég (tag vagy függő meghívó) lehet. Aki már vendég valamelyik
 * projektjében, az nem számít újnak.
 */
async function checkGuestLimit(ownerId, email, existingUser) {
  const limits = tiers.limitsOf(await tierOf(ownerId));
  if (limits.maxGuests == null) return;
  if (limits.maxGuests === 0) throw new HttpsError("resource-exhausted", "pro-required");
  const [projects, invites] = await Promise.all([
    db.collection("projects").where("ownerId", "==", ownerId).get(),
    db.collection("invites").where("ownerId", "==", ownerId).where("status", "==", "pending").get(),
  ]);
  const guests = new Set();
  for (const p of projects.docs) {
    for (const m of p.get("members") || []) if (m !== ownerId) guests.add(`uid:${m}`);
  }
  const emails = new Set(invites.docs.map((d) => d.get("email")));
  // A függő meghívók közül azok, akik már tagként is szerepelnek, egynek számítanak.
  for (const p of projects.docs) {
    const info = p.get("memberInfo") || {};
    for (const m of p.get("members") || []) {
      const e = info[m] && info[m].email;
      if (e) emails.delete(String(e).toLowerCase());
    }
  }
  emails.forEach((e) => guests.add(`email:${e}`));
  const already = (existingUser && guests.has(`uid:${existingUser.uid}`)) || guests.has(`email:${email}`);
  if (!already && guests.size >= limits.maxGuests) {
    throw new HttpsError("resource-exhausted", "guest-limit");
  }
}

exports.inviteToProject = onCall({ region: "europe-west1", secrets: [SMTP_URI] }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const email = normalizeEmail(data.email);
  const { ref: projectRef, snap: project } = await ownedProject(uid, data.projectId);
  const projectId = project.id;
  const members = project.get("members") || [];

  const existing = await userByEmail(email);
  if (existing && members.includes(existing.uid)) {
    throw new HttpsError("already-exists", "already-member");
  }
  await checkGuestLimit(uid, email, existing);

  const inviter = await memberInfoOf(uid);
  // A tulajdonos adatai is legyenek a tagok között.
  await projectRef.update({
    [`memberInfo.${uid}`]: { name: inviter.name, email: inviter.email },
  });

  const pending = await db.collection("invites")
    .where("projectId", "==", projectId)
    .where("email", "==", email)
    .where("status", "==", "pending")
    .limit(1).get();
  let inviteRef;
  if (pending.empty) {
    inviteRef = db.collection("invites").doc(crypto.randomBytes(16).toString("hex"));
    await inviteRef.set({
      projectId,
      projectName: project.get("name") || "",
      email,
      ownerId: uid,
      invitedBy: uid,
      invitedByName: inviter.name || inviter.email,
      status: "pending",
      createdAt: FieldValue.serverTimestamp(),
    });
  } else {
    inviteRef = pending.docs[0].ref;
    await inviteRef.update({
      projectName: project.get("name") || "",
      resentAt: FieldValue.serverTimestamp(),
    });
  }

  const inviterName = inviter.name || inviter.email;
  const projectName = project.get("name") || "";
  let locale = inviter.locale;
  if (existing) {
    const invitee = await memberInfoOf(existing.uid);
    locale = invitee.locale || locale;
    const hu = (locale || "hu").startsWith("hu");
    await deleteInviteNotifications(existing.uid, inviteRef.id);
    await notify(existing.uid, {
      title: hu ? "Projekt meghívó" : "Project invitation",
      body: hu
        ? `${inviterName} meghívott a(z) „${projectName}” projektbe.`
        : `${inviterName} invited you to the "${projectName}" project.`,
      kind: "invite",
      inviteId: inviteRef.id,
      projectId,
    });
  }

  const hu = (locale || "hu").startsWith("hu");
  const { subject, text } = inviteMail({
    hu,
    inviter: inviterName,
    project: projectName,
    link: `${appUrl()}/invite/${inviteRef.id}`,
    registered: !!existing,
  });
  try {
    await sendMail({ to: email, subject, text });
  } catch (e) {
    logger.error("Meghívó e-mail küldési hiba", { error: `${e.message}` });
    return { inviteId: inviteRef.id, registered: !!existing, mailed: false };
  }
  logger.info(`Meghívó kiküldve: ${projectId}/${inviteRef.id}`);
  return { inviteId: inviteRef.id, registered: !!existing, mailed: true };
});

/**
 * A meghívó adatai a meghívó linkjéhez (bejelentkezés nélkül is): kitől,
 * melyik projektbe, melyik címre szól, és van-e már ilyen felhasználó.
 */
exports.getInvite = onCall({ region: "europe-west1" }, async (req) => {
  const inviteId = cleanId((req.data || {}).inviteId, "inviteId");
  const snap = await db.doc(`invites/${inviteId}`).get();
  if (!snap.exists) throw new HttpsError("not-found", "invite");
  const d = snap.data();
  const registered = !!(await userByEmail(d.email));
  return {
    inviteId,
    projectId: d.projectId,
    projectName: d.projectName || "",
    invitedByName: d.invitedByName || "",
    email: d.email,
    status: d.status,
    registered,
  };
});

/** A meghívó elfogadása vagy elutasítása (a meghívott e-mail címével). */
exports.respondToInvite = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const accept = data.accept === true;
  const inviteRef = db.doc(`invites/${cleanId(data.inviteId, "inviteId")}`);
  const myEmail = String(req.auth.token.email || "").toLowerCase();
  const me = await memberInfoOf(uid);

  const result = await db.runTransaction(async (tx) => {
    const invite = await tx.get(inviteRef);
    if (!invite.exists) throw new HttpsError("not-found", "invite");
    const d = invite.data();
    if (d.email !== myEmail) throw new HttpsError("permission-denied", "wrong-email");
    if (d.status !== "pending") throw new HttpsError("failed-precondition", d.status);
    const projectRef = db.doc(`projects/${d.projectId}`);
    const project = await tx.get(projectRef);
    if (!project.exists) {
      tx.update(inviteRef, { status: "revoked" });
      throw new HttpsError("not-found", "project");
    }
    tx.update(inviteRef, {
      status: accept ? "accepted" : "declined",
      respondedBy: uid,
      respondedAt: FieldValue.serverTimestamp(),
    });
    if (!accept) return { project, members: null, invite: d };
    const members = [...new Set([...(project.get("members") || []), uid])];
    tx.update(projectRef, {
      members,
      [`memberInfo.${uid}`]: { name: me.name, email: me.email || myEmail },
    });
    return { project, members, invite: d };
  });

  await deleteInviteNotifications(uid, inviteRef.id);
  const { project, members, invite } = result;
  if (members) await syncAccess(project.id, members);

  // A meghívó értesítést kap a válaszról.
  const owner = await memberInfoOf(invite.invitedBy);
  const hu = (owner.locale || "hu").startsWith("hu");
  const who = me.name || myEmail;
  const name = project.get("name") || "";
  await notify(invite.invitedBy, {
    title: hu ? "Projekt meghívó" : "Project invitation",
    body: accept
      ? (hu ? `${who} elfogadta a meghívást a(z) „${name}” projektbe.`
        : `${who} accepted your invitation to "${name}".`)
      : (hu ? `${who} elutasította a meghívást a(z) „${name}” projektbe.`
        : `${who} declined your invitation to "${name}".`),
    kind: "system",
    projectId: project.id,
  });
  return { projectId: accept ? project.id : null };
});

/** Tag eltávolítása a projektből (a tulajdonos, vagy kilépéskor saját maga). */
async function removeFromProject(projectId, uid) {
  const ref = db.doc(`projects/${cleanId(projectId, "projectId")}`);
  const members = await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) throw new HttpsError("not-found", "project");
    if (snap.get("ownerId") === uid) throw new HttpsError("failed-precondition", "owner");
    const next = (snap.get("members") || []).filter((m) => m !== uid);
    tx.update(ref, {
      members: next,
      [`memberInfo.${uid}`]: FieldValue.delete(),
    });
    return next;
  });
  await syncAccess(ref.id, members);
}

/** Kilépés egy velem megosztott projektből. */
exports.leaveProject = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const projectId = cleanId((req.data || {}).projectId, "projectId");
  const snap = await db.doc(`projects/${projectId}`).get();
  if (!snap.exists || !(snap.get("members") || []).includes(uid)) {
    throw new HttpsError("not-found", "project");
  }
  await removeFromProject(projectId, uid);
  return { ok: true };
});

/** Közreműködő eltávolítása (csak a tulajdonos). */
exports.removeMember = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const { snap } = await ownedProject(uid, data.projectId);
  const member = cleanId(data.uid, "uid");
  if (!(snap.get("members") || []).includes(member)) {
    throw new HttpsError("not-found", "member");
  }
  await removeFromProject(snap.id, member);
  return { ok: true };
});

/** Függő meghívó visszavonása (csak a tulajdonos). */
exports.revokeInvite = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const ref = db.doc(`invites/${cleanId((req.data || {}).inviteId, "inviteId")}`);
  const snap = await ref.get();
  if (!snap.exists || snap.get("ownerId") !== uid) throw new HttpsError("not-found", "invite");
  if (snap.get("status") !== "pending") return { ok: true };
  await ref.update({ status: "revoked" });
  const invitee = await userByEmail(snap.get("email"));
  if (invitee) await deleteInviteNotifications(invitee.uid, ref.id);
  return { ok: true };
});

// ---------------------------------------------------------------------------
// Jegyzetek valós idejű közös szerkesztése (Realtime Database)
//
// A szerkesztés élő csatornája a Realtime Database `live/{noteId}` ága
// (napló, checkpoint, jelenlét, szerkesztési zár). A biztonsági szabályok a
// `noteAccess/{noteId}/{uid}` alapján engednek hozzáférést; ezt csak ezek a
// függvények írják, a Firestore jegyzet `access` mezőjéből (ami a projekt
// tagjainak másolata). A Firestore marad az igazság forrása.
// ---------------------------------------------------------------------------

/** A Realtime Database példány (europe-west1, felülírható: LIVE_DATABASE_URL). */
function liveDb() {
  let url = process.env.LIVE_DATABASE_URL;
  if (!url) {
    try {
      url = JSON.parse(process.env.FIREBASE_CONFIG || "{}").databaseURL;
    } catch (_) {
      url = undefined;
    }
  }
  if (!url) {
    const project = process.env.GCLOUD_PROJECT || process.env.GOOGLE_CLOUD_PROJECT;
    url = `https://${project}-default-rtdb.europe-west1.firebasedatabase.app`;
  }
  return admin.database(admin.app(), url);
}

/**
 * A jegyzet élő csatornájának jogosultjai. Értéke `true` (teljes élő
 * szerkesztés, ha a projekt tulajdonosa fizetős), különben "lock" (csak a
 * szerkesztési zár: egyszerre egy ember szerkeszt).
 */
function accessMap(access, live = true) {
  const map = {};
  for (const uid of Array.isArray(access) ? access : []) {
    if (typeof uid === "string" && uid && !/[.#$\[\]/]/.test(uid)) map[uid] = live ? true : "lock";
  }
  return map;
}

/** A jegyzet projektjének tulajdonosa fizetős-e (élő szerkesztéshez). */
async function noteLiveAllowed(noteData) {
  const projectId = noteData && noteData.projectId;
  if (!projectId) return false;
  const project = await db.doc(`projects/${projectId}`).get();
  if (!project.exists) return false;
  return tiers.limitsOf(projectOwnerTier(project.data())).liveEditing;
}

/**
 * A jegyzet hozzáférési listájának tükrözése a Realtime Database-be
 * (létrehozáskor és tagváltozáskor), törléskor az élő adatok törlése.
 */
exports.syncNoteLiveAccess = onDocumentWritten(
  { document: "notes/{noteId}", region: "europe-west1" },
  async (event) => {
    const noteId = event.params.noteId;
    const before = event.data && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after.exists ? event.data.after.data() : null;
    const rtdb = liveDb();
    if (!after) {
      await rtdb.ref().update({ [`noteAccess/${noteId}`]: null, [`live/${noteId}`]: null });
      return;
    }
    const prev = JSON.stringify(Object.keys(accessMap(before && before.access)).sort());
    const next = JSON.stringify(Object.keys(accessMap(after.access)).sort());
    if (before && prev === next) return;
    await rtdb.ref(`noteAccess/${noteId}`).set(accessMap(after.access, await noteLiveAllowed(after)));
  },
);

/**
 * Belépés egy jegyzet élő csatornájába: ha a hívó szerepel a jegyzet
 * `access` listájában, a hozzáférés bekerül a Realtime Database-be (a
 * funkció előtt létrehozott jegyzetekhez, illetve ha a tükrözés késik).
 */
exports.joinLiveNote = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const noteId = cleanId((req.data || {}).noteId, "noteId");
  const snap = await db.doc(`notes/${noteId}`).get();
  if (!snap.exists || !(snap.get("access") || []).includes(uid)) {
    throw new HttpsError("permission-denied", "note");
  }
  const live = await noteLiveAllowed(snap.data());
  await liveDb().ref(`noteAccess/${noteId}`).set(accessMap(snap.get("access"), live));
  return { ok: true, live };
});

/** Megjelenített név: név, különben e-mail. */
async function displayNameOf(uid) {
  if (!uid) return "";
  const info = await memberInfoOf(uid);
  return info.name || info.email || "";
}

/**
 * Megjegyzés egy feladathoz: az @említett tagok (akik hozzáférnek a
 * feladathoz, és nem a szerző) értesítést kapnak.
 */
exports.notifyCommentMentions = onDocumentCreated(
  { document: "tasks/{taskId}/comments/{commentId}", region: "europe-west1" },
  async (event) => {
    const comment = event.data && event.data.data();
    if (!comment) return;
    const taskId = event.params.taskId;
    const taskSnap = await db.doc(`tasks/${taskId}`).get();
    if (!taskSnap.exists) return;
    const access = taskSnap.get("access") || [];
    const mentions = [...new Set(Array.isArray(comment.mentions) ? comment.mentions : [])]
      .filter((u) => typeof u === "string" && u !== comment.authorId && access.includes(u));
    if (!mentions.length) return;
    const author = await displayNameOf(comment.authorId);
    const taskTitle = taskSnap.get("title") || "";
    const text = String(comment.text || "");
    const snippet = text.length > 140 ? `${text.slice(0, 140)}…` : text;
    await Promise.all(mentions.map(async (uid) => {
      const info = await memberInfoOf(uid);
      const hu = (info.locale || "hu").startsWith("hu");
      await notify(uid, {
        title: hu
          ? `${author} megemlített: ${taskTitle}`
          : `${author} mentioned you: ${taskTitle}`,
        body: snippet,
        kind: "mention",
        projectId: taskSnap.get("projectId") || null,
        taskId,
      });
    }));
  },
);

/** Feladat hozzárendelése: az új felelős értesítést kap (ha nem saját maga tette). */
exports.notifyTaskAssigned = onDocumentWritten(
  { document: "tasks/{taskId}", region: "europe-west1" },
  async (event) => {
    const before = event.data && event.data.before.exists ? event.data.before.data() : null;
    const after = event.data && event.data.after.exists ? event.data.after.data() : null;
    if (!after) return;
    const assignee = after.assigneeId || null;
    if (!assignee || (before && before.assigneeId === assignee)) return;
    const actor = after.updatedBy || after.createdBy || null;
    if (actor === assignee) return;
    if (!(after.access || []).includes(assignee)) return;
    const [who, info, project] = await Promise.all([
      displayNameOf(actor),
      memberInfoOf(assignee),
      after.projectId ? db.doc(`projects/${after.projectId}`).get() : null,
    ]);
    const hu = (info.locale || "hu").startsWith("hu");
    const projectName = (project && project.exists && project.get("name")) || "";
    await notify(assignee, {
      title: hu ? `Új feladatod: ${after.title || ""}` : `New task for you: ${after.title || ""}`,
      body: hu
        ? `${who || "Valaki"} rád bízta${projectName ? ` (${projectName})` : ""}.`
        : `${who || "Someone"} assigned it to you${projectName ? ` (${projectName})` : ""}.`,
      kind: "assigned",
      projectId: after.projectId || null,
      taskId: event.params.taskId,
    });
  },
);

/** Feladat törlésekor a megjegyzései is törlődnek. */
exports.cleanupTaskComments = onDocumentDeleted(
  { document: "tasks/{taskId}", region: "europe-west1" },
  async (event) => {
    await db.recursiveDelete(db.collection(`tasks/${event.params.taskId}/comments`));
  },
);

// ---------------------------------------------------------------------------
// Előfizetés (Free / Pro, később Team).
//
// `subscriptions/{uid}`: { tier, tierUntil, source, trialUsed, trialUntil,
//   storageBytes, ownedProjects, updatedAt }. Az app csak olvassa, írni csak
// ezek a függvények írnak. A csomag a `tierUntil` időpontig érvényes (null =
// lejárat nélkül); lejárat után free (lásd tiers.effectiveTier).
//
// A projekteken tükrözzük a tulajdonos csomagját (`ownerTier`,
// `ownerTierUntil`), hogy a tagok appja és a szabályok is lássák (pl. élő
// szerkesztés, csatolás). Free csomagban a 3 saját projekten felülieket
// `readOnly: true` jelzi: csak olvashatók, nem törlődnek.
// ---------------------------------------------------------------------------

const { onRequest } = require("firebase-functions/v2/https");
const { onObjectFinalized, onObjectDeleted } = require("firebase-functions/v2/storage");
const tiers = require("./tiers");

/**
 * Az előfizetés kézi kezelésének kulcsa (az adminSubscription végponthoz).
 * Beállítás: firebase functions:secrets:set ADMIN_API_KEY
 */
const ADMIN_API_KEY = defineSecret("ADMIN_API_KEY");


function subRef(uid) {
  return db.doc(`subscriptions/${uid}`);
}

async function subscriptionOf(uid) {
  const snap = await subRef(uid).get();
  return snap.exists ? snap.data() : {};
}

/** Az érvényes csomag lejárata (a saját vagy a csapaté, amelyik ad). */
function effectiveUntil(sub) {
  const tier = tiers.effectiveTier(sub);
  if (tier === "free") return null;
  const own = tiers.validTier(sub.tier, sub.tierUntil, Date.now());
  return (own === tier ? sub.tierUntil : sub.teamTierUntil) || null;
}

async function tierOf(uid) {
  return tiers.effectiveTier(await subscriptionOf(uid));
}

/** A projekt tulajdonosának érvényes csomagja a projekt tükrözött mezőiből. */
function projectOwnerTier(projectData) {
  return tiers.effectiveTier({
    tier: projectData && projectData.ownerTier,
    tierUntil: projectData && projectData.ownerTierUntil,
  });
}

/**
 * A csomag érvényesítése egy felhasználó minden saját projektjén: tükrözött
 * csomag, csak olvasható projektek, élő szerkesztés hozzáférése.
 */
async function applyTier(uid) {
  const sub = await subscriptionOf(uid);
  const tier = tiers.effectiveTier(sub);
  const limits = tiers.limitsOf(tier);
  const owned = await db.collection("projects").where("ownerId", "==", uid).get();

  // Free csomagban az aktív (nem archivált), legutóbb használt projektek
  // maradnak írhatók, a többi csak olvasható lesz. Semmi nem törlődik.
  const writable = new Set();
  if (limits.maxOwnedProjects == null) {
    owned.docs.forEach((d) => writable.add(d.id));
  } else {
    const ms = (d, f) => tiers.toMillis(d.get(f)) || 0;
    const ranked = [...owned.docs].sort((a, b) => {
      const arch = (a.get("archived") === true) - (b.get("archived") === true);
      if (arch !== 0) return arch;
      if (!!a.get("readOnly") !== !!b.get("readOnly")) return a.get("readOnly") ? 1 : -1;
      return (ms(b, "updatedAt") || ms(b, "createdAt")) - (ms(a, "updatedAt") || ms(a, "createdAt"));
    });
    ranked.slice(0, limits.maxOwnedProjects).forEach((d) => writable.add(d.id));
  }

  const until = effectiveUntil(sub);
  for (let i = 0; i < owned.docs.length; i += 400) {
    const batch = db.batch();
    for (const d of owned.docs.slice(i, i + 400)) {
      batch.update(d.ref, {
        ownerTier: tier,
        ownerTierUntil: tier === "free" ? null : until,
        readOnly: !writable.has(d.id),
      });
    }
    await batch.commit();
  }
  await subRef(uid).set({ ownedProjects: owned.size }, { merge: true });

  // Élő szerkesztés: fizetős tulajdonosnál teljes, egyébként csak a
  // szerkesztési zár (lásd database.rules.json).
  const rtdb = liveDb();
  for (const project of owned.docs) {
    const notes = await db.collection("notes").where("projectId", "==", project.id).get();
    if (notes.empty) continue;
    const updates = {};
    for (const n of notes.docs) {
      updates[`noteAccess/${n.id}`] = accessMap(n.get("access"), limits.liveEditing);
    }
    await rtdb.ref().update(updates);
  }
  logger.info(`Csomag érvényesítve: ${uid} → ${tier}`, { projects: owned.size });
  return tier;
}

/** A csomag mezőinek változásakor az érvényesítés. */
exports.onSubscriptionWritten = onDocumentWritten(
  { document: "subscriptions/{uid}", region: "europe-west1" },
  async (event) => {
    const before = event.data.before.exists ? event.data.before.data() : {};
    const after = event.data.after.exists ? event.data.after.data() : {};
    const same = (before.tier || "free") === (after.tier || "free") &&
      tiers.toMillis(before.tierUntil) === tiers.toMillis(after.tierUntil) &&
      (before.teamTier || "free") === (after.teamTier || "free") &&
      tiers.toMillis(before.teamTierUntil) === tiers.toMillis(after.teamTierUntil);
    if (same) return;
    await applyTier(event.params.uid);
  },
);

/**
 * Óránként: a lejárt előfizetések visszaállítása free-re (a triggert ez
 * indítja el, ami a projekteket is frissíti).
 */
exports.expireSubscriptions = onSchedule(
  { schedule: "every 60 minutes", region: "europe-west1" },
  async () => {
    const snap = await db.collection("subscriptions")
      .where("tierUntil", "<=", Timestamp.now()).get();
    for (const d of snap.docs) {
      if ((d.get("tier") || "free") === "free") continue;
      await d.ref.update({
        tier: "free",
        tierUntil: null,
        previousTier: d.get("tier"),
        expiredAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
  },
);

/** Új projekt: tükrözött csomag, számláló, és free korlát fölött csak olvasható. */
exports.onProjectCreated = onDocumentCreated(
  { document: "projects/{projectId}", region: "europe-west1" },
  async (event) => {
    const ownerId = event.data.get("ownerId");
    if (!ownerId) return;
    const sub = await subscriptionOf(ownerId);
    const tier = tiers.effectiveTier(sub);
    const limits = tiers.limitsOf(tier);
    const owned = await db.collection("projects").where("ownerId", "==", ownerId).get();
    // Hányadik saját projekt ez (létrehozás szerint; egyszerre több
    // létrehozásnál is egyértelmű). A korlát fölötti új projekt csak
    // olvasható; a szabályok ezt normál esetben meg sem engedik.
    const ms = (d) => tiers.toMillis(d.get("createdAt")) || 0;
    const mine = ms(event.data);
    const rank = owned.docs.filter((d) =>
      ms(d) < mine || (ms(d) === mine && d.id <= event.data.id)).length;
    await event.data.ref.update({
      ownerTier: tier,
      ownerTierUntil: effectiveUntil(sub),
      readOnly: limits.maxOwnedProjects != null && rank > limits.maxOwnedProjects,
    });
    await subRef(ownerId).set({ ownedProjects: owned.size }, { merge: true });
    // Csapatprojekt: a csapat minden tagja tag lesz benne.
    const teamId = event.data.get("teamId");
    if (teamId) await shareWithTeam(event.data.ref, teamId, ownerId);
  },
);

exports.onProjectDeleted = onDocumentDeleted(
  { document: "projects/{projectId}", region: "europe-west1" },
  async (event) => {
    const ownerId = event.data.get("ownerId");
    if (!ownerId) return;
    const count = (await db.collection("projects")
      .where("ownerId", "==", ownerId).count().get()).data().count;
    await subRef(ownerId).set({ ownedProjects: count }, { merge: true });
  },
);

/** 14 napos Pro próba, felhasználónként egyszer. */
exports.startTrial = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const ref = subRef(uid);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const d = snap.exists ? snap.data() : {};
    if (d.trialUsed) throw new HttpsError("failed-precondition", "trial-used");
    if (tiers.effectiveTier(d) !== "free") throw new HttpsError("failed-precondition", "already-paid");
    const until = Timestamp.fromMillis(Date.now() + tiers.TRIAL_DAYS * 86400000);
    tx.set(ref, {
      tier: "pro",
      tierUntil: until,
      source: "trial",
      trialUsed: true,
      trialStartedAt: FieldValue.serverTimestamp(),
      trialUntil: until,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    return { tier: "pro", tierUntil: until.toDate().toISOString() };
  });
});

function sameSecret(a, b) {
  const x = Buffer.from(String(a || ""));
  const y = Buffer.from(String(b || ""));
  return x.length === y.length && crypto.timingSafeEqual(x, y);
}

function describe(uid, d) {
  const until = tiers.toMillis(d.tierUntil);
  return {
    uid,
    tier: d.tier || "free",
    effectiveTier: tiers.effectiveTier(d),
    tierUntil: until == null ? null : new Date(until).toISOString(),
    source: d.source || null,
    trialUsed: !!d.trialUsed,
    storageBytes: d.storageBytes || 0,
    ownedProjects: d.ownedProjects || 0,
  };
}

/**
 * Az előfizetés kézi kezelése (amíg nincs fizetési szolgáltató).
 *
 *   POST https://europe-west1-<projekt>.cloudfunctions.net/adminSubscription
 *   Fejléc: x-admin-key: <ADMIN_API_KEY>
 *   Törzs (JSON):
 *     { "email": "valaki@pelda.hu", "action": "activate", "tier": "pro", "days": 30 }
 *     { "email": "...", "action": "activate", "tier": "pro", "until": "2027-12-31" }
 *     { "email": "...", "action": "activate", "tier": "pro", "forever": true }
 *     { "email": "...", "action": "extend", "days": 365 }
 *     { "email": "...", "action": "cancel" }
 *     { "email": "...", "action": "status" }
 *     { "email": "...", "action": "resetTrial" }
 *     { "action": "syncAll" }   – minden felhasználó újraellenőrzése
 *   Az "email" helyett "uid" is megadható.
 */
exports.adminSubscription = onRequest(
  { region: "europe-west1", secrets: [ADMIN_API_KEY] },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "POST only" });
      return;
    }
    if (!sameSecret(req.get("x-admin-key"), ADMIN_API_KEY.value())) {
      res.status(401).json({ error: "unauthorized" });
      return;
    }
    const body = typeof req.body === "object" && req.body ? req.body : {};
    const action = String(body.action || "");
    try {
      if (action === "syncAll") {
        const owners = new Set();
        const projects = await db.collection("projects").select("ownerId").get();
        projects.docs.forEach((d) => d.get("ownerId") && owners.add(d.get("ownerId")));
        for (const uid of owners) await applyTier(uid);
        res.json({ ok: true, users: owners.size });
        return;
      }

      let uid = typeof body.uid === "string" ? body.uid : null;
      if (!uid && body.email) {
        const user = await userByEmail(String(body.email).trim().toLowerCase());
        if (!user) {
          res.status(404).json({ error: "user-not-found" });
          return;
        }
        uid = user.uid;
      }
      if (!uid || uid.includes("/")) {
        res.status(400).json({ error: "email or uid required" });
        return;
      }
      const ref = subRef(uid);
      const current = await subscriptionOf(uid);
      const now = Date.now();
      const days = body.days == null ? null : Number(body.days);
      if (days != null && (!Number.isFinite(days) || days <= 0 || days > 3660)) {
        res.status(400).json({ error: "days must be 1..3660" });
        return;
      }
      const tier = body.tier == null ? null : String(body.tier);
      if (tier != null && !tiers.TIER_NAMES.includes(tier)) {
        res.status(400).json({ error: `tier must be one of ${tiers.TIER_NAMES.join(", ")}` });
        return;
      }

      // Csapat előfizetés kézzel: {"team": true, "email": <bármely tag>}.
      if (body.team === true) {
        const teamId = current.teamId;
        if (!teamId) {
          res.status(404).json({ error: "team-not-found" });
          return;
        }
        const teamRef = db.doc(`teams/${teamId}`);
        const team = (await teamRef.get()).data() || {};
        let tu;
        if (action === "status") {
          res.json({ ok: true, team: {
            teamId, name: team.name, tier: team.tier, seats: team.seats,
            members: (team.members || []).length, storageBytes: team.storageBytes || 0,
            tierUntil: tiers.toMillis(team.tierUntil) ? new Date(tiers.toMillis(team.tierUntil)).toISOString() : null,
          } });
          return;
        } else if (action === "activate") {
          tu = body.forever === true ? { tier: "team", tierUntil: null } :
            { tier: "team", tierUntil: Timestamp.fromMillis(body.until ? Date.parse(String(body.until)) : now + (days || 30) * 86400000) };
        } else if (action === "extend") {
          const base = tiers.validTier(team.tier, team.tierUntil, now) === "free" ? now : (tiers.toMillis(team.tierUntil) || now);
          tu = { tier: "team", tierUntil: Timestamp.fromMillis(Math.max(base, now) + (days || 30) * 86400000) };
        } else if (action === "cancel") {
          tu = { tier: "free", tierUntil: null };
        } else {
          res.status(400).json({ error: "team action must be activate | extend | cancel | status" });
          return;
        }
        if (tu.tierUntil && !Number.isFinite(tu.tierUntil.toMillis())) {
          res.status(400).json({ error: "until must be ISO 8601" });
          return;
        }
        await teamRef.update({ ...tu, source: "manual" });
        await mirrorTeam(await teamRef.get());
        for (const m of team.members || []) await applyTier(m);
        logger.info(`Csapat előfizetés kézzel: ${action} ${teamId}`);
        res.json({ ok: true, teamId, tier: tu.tier, tierUntil: tu.tierUntil ? new Date(tu.tierUntil.toMillis()).toISOString() : null });
        return;
      }

      let update;
      switch (action) {
        case "activate": {
          let until;
          if (body.forever === true) {
            until = null;
          } else if (body.until) {
            const t = Date.parse(String(body.until));
            if (!Number.isFinite(t) || t <= now) {
              res.status(400).json({ error: "until must be a future date (ISO 8601)" });
              return;
            }
            until = Timestamp.fromMillis(t);
          } else {
            until = Timestamp.fromMillis(now + (days || 30) * 86400000);
          }
          update = { tier: tier || "pro", tierUntil: until, source: "manual" };
          break;
        }
        case "extend": {
          const active = tiers.effectiveTier(current) !== "free";
          const base = active ? (tiers.toMillis(current.tierUntil) || null) : now;
          if (active && base == null) {
            res.status(400).json({ error: "subscription has no expiry" });
            return;
          }
          update = {
            tier: tier || (active ? current.tier : "pro"),
            tierUntil: Timestamp.fromMillis(Math.max(base, now) + (days || 30) * 86400000),
            source: "manual",
          };
          break;
        }
        case "cancel":
          update = { tier: "free", tierUntil: null, previousTier: current.tier || "free", source: "manual" };
          break;
        case "resetTrial":
          update = { trialUsed: false };
          break;
        case "status":
          res.json({ ok: true, subscription: describe(uid, current) });
          return;
        default:
          res.status(400).json({ error: "action must be activate | extend | cancel | status | resetTrial | syncAll" });
          return;
      }
      await ref.set({ ...update, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
      // A trigger is lefut, de itt rögtön érvényesítjük, hogy a válasz már a
      // végállapotot tükrözze.
      if (action !== "resetTrial") await applyTier(uid);
      logger.info(`Előfizetés kézzel: ${action} ${uid}`, update);
      res.json({ ok: true, subscription: describe(uid, await subscriptionOf(uid)) });
    } catch (e) {
      logger.error("adminSubscription hiba", { error: `${e.message}` });
      res.status(500).json({ error: "internal" });
    }
  },
);

// ---------------------------------------------------------------------------
// Tárhely: a feladatok csatolmányai a feltöltő ágán vannak
// (users/{uid}/tasks/{taskId}/...), de a projekt tulajdonosának kvótájába
// számítanak (customMetadata.billTo). A szabályok a fájlméretet és a
// fizetős csomagot ellenőrzik, itt a pontos kvótát és a billTo helyességét.
// ---------------------------------------------------------------------------

const TASK_FILE = /^users\/([^/]+)\/tasks\/([^/]+)\/[^/]+$/;

/** Kinek a kvótájába számít a feladat csatolmánya. */
async function billingOwner(uploader, taskId) {
  const task = await db.doc(`tasks/${taskId}`).get();
  const projectId = task.exists ? task.get("projectId") : "";
  if (!projectId) return uploader;
  const project = await db.doc(`projects/${projectId}`).get();
  return (project.exists && project.get("ownerId")) || uploader;
}

exports.onAttachmentUploaded = onObjectFinalized({ region: "us-east1" }, async (event) => {
  const obj = event.data;
  const m = TASK_FILE.exec(obj.name || "");
  if (!m) return;
  const [, uploader, taskId] = m;
  const meta = obj.metadata || {};
  if (meta.billed === "yes") return;
  const size = Number(obj.size) || 0;
  const file = admin.storage().bucket(obj.bucket).file(obj.name);
  const owner = await billingOwner(uploader, taskId);

  let accepted = meta.billTo === owner;
  let billedTeam = "";
  if (accepted) {
    accepted = await db.runTransaction(async (tx) => {
      const snap = await tx.get(subRef(owner));
      const d = snap.exists ? snap.data() : {};
      const tier = tiers.effectiveTier(d);
      const limits = tiers.limitsOf(tier);
      if (!limits.uploads || size > limits.maxFileBytes) return false;
      // Team csomagban a csapat közös kvótájába (helyenként 20 GB).
      if (tier === "team" && d.teamId) {
        const teamRef = db.doc(`teams/${d.teamId}`);
        const team = await tx.get(teamRef);
        if (!team.exists) return false;
        const quota = limits.storageQuotaBytes * Math.max(tiers.TEAM_MIN_SEATS, team.get("seats") || 0);
        const used = team.get("storageBytes") || 0;
        if (used + size > quota) return false;
        tx.update(teamRef, {
          storageBytes: FieldValue.increment(size),
          quotaFull: used + size >= quota - limits.maxFileBytes,
        });
        billedTeam = d.teamId;
        return true;
      }
      const used = d.storageBytes || 0;
      if (used + size > limits.storageQuotaBytes) return false;
      tx.set(subRef(owner), { storageBytes: FieldValue.increment(size) }, { merge: true });
      return true;
    });
  }
  if (!accepted) {
    logger.warn(`Csatolmány elutasítva (kvóta/jogosultság): ${obj.name}`, { owner, billTo: meta.billTo });
    await file.delete({ ignoreNotFound: true });
    return;
  }
  await file.setMetadata({ metadata: { billed: "yes", billTo: owner, billTeam: billedTeam } });
});

exports.onAttachmentDeleted = onObjectDeleted({ region: "us-east1" }, async (event) => {
  const obj = event.data;
  if (!TASK_FILE.test(obj.name || "")) return;
  const meta = obj.metadata || {};
  if (meta.billed !== "yes" || !meta.billTo) return;
  const size = Number(obj.size) || 0;
  if (meta.billTeam) {
    const teamRef = db.doc(`teams/${meta.billTeam}`);
    await db.runTransaction(async (tx) => {
      const team = await tx.get(teamRef);
      if (!team.exists) return;
      const used = Math.max(0, (team.get("storageBytes") || 0) - size);
      const quota = tiers.TIERS.team.storageQuotaBytes *
        Math.max(tiers.TEAM_MIN_SEATS, team.get("seats") || 0);
      tx.update(teamRef, {
        storageBytes: used,
        quotaFull: used >= quota - tiers.TIERS.team.maxFileBytes,
      });
    });
    return;
  }
  const ref = subRef(meta.billTo);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const used = (snap.exists && snap.get("storageBytes")) || 0;
    tx.set(ref, { storageBytes: Math.max(0, used - size) }, { merge: true });
  });
});

// ---------------------------------------------------------------------------
// Paddle Billing (webes előfizetés).
//
// Folyamat: az app a `createCheckout` függvényt hívja (havi/éves) → itt
// Paddle tranzakció készül a felhasználó Paddle ügyfelével és
// custom_data.uid-dal → az app megnyitja a tranzakció fizetési linkjét
// (az alapértelmezett fizetési link a Hostingon lévő /pay.html, ami a
// Paddle.js-sel megnyitja a fizetést). Fizetés után a Paddle webhookot küld
// (`paddleWebhook`), ami beállítja a `tier` / `tierUntil` mezőket; innen a
// már meglévő `onSubscriptionWritten` érvényesíti a csomagot.
// Kezelés, lemondás: `paddlePortal` → Paddle ügyfélportál.
//
// Beállítás (lásd docs/subscriptions.md):
//   titkok:   PADDLE_API_KEY, PADDLE_WEBHOOK_SECRET
//   paraméterek (functions/.env): PADDLE_ENV (sandbox | production),
//             PADDLE_PRICE_PRO_MONTHLY, PADDLE_PRICE_PRO_YEARLY
// ---------------------------------------------------------------------------

const { defineString } = require("firebase-functions/params");

const PADDLE_API_KEY = defineSecret("PADDLE_API_KEY");
const PADDLE_WEBHOOK_SECRET = defineSecret("PADDLE_WEBHOOK_SECRET");
const PADDLE_ENV = defineString("PADDLE_ENV", { default: "sandbox" });
const PADDLE_PRICE_PRO_MONTHLY = defineString("PADDLE_PRICE_PRO_MONTHLY", { default: "" });
const PADDLE_PRICE_PRO_YEARLY = defineString("PADDLE_PRICE_PRO_YEARLY", { default: "" });
const PADDLE_PRICE_TEAM_MONTHLY = defineString("PADDLE_PRICE_TEAM_MONTHLY", { default: "" });
const PADDLE_PRICE_TEAM_YEARLY = defineString("PADDLE_PRICE_TEAM_YEARLY", { default: "" });

/** A csomagok Paddle ár-azonosítói (később pl. Team árak is ide). */
function paddlePrices() {
  return {
    "pro.monthly": { tier: "pro", priceId: PADDLE_PRICE_PRO_MONTHLY.value() },
    "pro.yearly": { tier: "pro", priceId: PADDLE_PRICE_PRO_YEARLY.value() },
    "team.monthly": { tier: "team", priceId: PADDLE_PRICE_TEAM_MONTHLY.value() },
    "team.yearly": { tier: "team", priceId: PADDLE_PRICE_TEAM_YEARLY.value() },
  };
}

function tierOfPrice(priceId) {
  const found = Object.values(paddlePrices()).find((p) => p.priceId && p.priceId === priceId);
  return found ? found.tier : null;
}

const { verifyPaddleSignature, subscriptionFromPaddle: fromPaddle } = require("./paddle");

const PADDLE_ACTIVE = ["active", "trialing", "past_due"];

function subscriptionFromPaddle(data) {
  return fromPaddle(data, tierOfPrice);
}

async function paddleApi(method, path, body) {
  const base = PADDLE_ENV.value() === "production"
    ? "https://api.paddle.com"
    : "https://sandbox-api.paddle.com";
  const res = await fetch(base + path, {
    method,
    headers: {
      "Authorization": `Bearer ${PADDLE_API_KEY.value()}`,
      "Content-Type": "application/json",
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) {
    logger.error(`Paddle API hiba: ${method} ${path}`, { status: res.status, error: json.error });
    throw new HttpsError("internal", "paddle");
  }
  return json.data;
}

/** A felhasználó Paddle ügyfele (e-mail alapján keresve vagy létrehozva). */
async function paddleCustomer(uid, email, current) {
  if (current.paddleCustomerId) return current.paddleCustomerId;
  const found = await paddleApi("GET", `/customers?email=${encodeURIComponent(email)}`);
  let id = Array.isArray(found) && found[0] ? found[0].id : null;
  if (!id) {
    const info = await memberInfoOf(uid);
    const created = await paddleApi("POST", "/customers", {
      email,
      name: info.name || undefined,
      custom_data: { uid },
    });
    id = created.id;
  }
  await subRef(uid).set({ paddleCustomerId: id }, { merge: true });
  return id;
}

/** Fizetési link a választott csomaghoz (havi/éves). */
exports.createCheckout = onCall(
  { region: "europe-west1", secrets: [PADDLE_API_KEY] },
  async (req) => {
    const uid = requireUid(req);
    const plan = String((req.data || {}).plan || "pro.monthly");
    const price = paddlePrices()[plan];
    if (!price || !price.priceId) throw new HttpsError("invalid-argument", "plan");
    const email = String(req.auth.token.email || "");
    if (!email) throw new HttpsError("failed-precondition", "no-email");
    const current = await subscriptionOf(uid);
    let quantity = 1;
    const custom = { uid };
    if (price.tier === "team") {
      // Csapat előfizetés: csak a tulajdonos indíthatja, a helyek száma a
      // tagok száma (legalább 2).
      const { snap: team } = await teamOf(uid, ["owner"]);
      if (PADDLE_ACTIVE.includes(team.get("paddleStatus"))) {
        throw new HttpsError("already-exists", "already-subscribed");
      }
      quantity = Math.max(tiers.TEAM_MIN_SEATS, (team.get("members") || []).length);
      custom.teamId = team.id;
    } else if (current.source === "paddle" && current.paddleSubscriptionId &&
        PADDLE_ACTIVE.includes(current.paddleStatus)) {
      throw new HttpsError("already-exists", "already-subscribed");
    }
    const customerId = await paddleCustomer(uid, email, current);
    const tx = await paddleApi("POST", "/transactions", {
      items: [{ price_id: price.priceId, quantity }],
      customer_id: customerId,
      custom_data: custom,
      collection_mode: "automatic",
    });
    const url = tx && tx.checkout && tx.checkout.url;
    if (!url) {
      logger.error("Nincs fizetési link: a Paddle-ben be kell állítani az alapértelmezett fizetési linket (/pay.html).");
      throw new HttpsError("failed-precondition", "no-checkout-url");
    }
    return { url, transactionId: tx.id };
  },
);

/** Paddle ügyfélportál (kártya, számlák, lemondás). */
exports.paddlePortal = onCall(
  { region: "europe-west1", secrets: [PADDLE_API_KEY] },
  async (req) => {
    const uid = requireUid(req);
    let current = await subscriptionOf(uid);
    // A csapat előfizetését a tulajdonosa kezeli.
    if ((req.data || {}).team === true) {
      const { snap: team } = await teamOf(uid, ["owner"]);
      current = team.data();
    }
    if (!current.paddleCustomerId) throw new HttpsError("failed-precondition", "no-customer");
    const session = await paddleApi("POST", `/customers/${current.paddleCustomerId}/portal-sessions`, {
      subscription_ids: current.paddleSubscriptionId ? [current.paddleSubscriptionId] : [],
    });
    return { url: session.urls.general.overview };
  },
);

/** A paddle.js ezredmásodpercei → Firestore Timestamp. */
function toFirestoreTimes(fields) {
  const out = { ...fields };
  for (const k of ["tierUntil", "currentPeriodEnd"]) {
    out[k] = out[k] == null ? null : Timestamp.fromMillis(out[k]);
  }
  return out;
}

async function uidForPaddle(data) {
  const fromCustom = data.custom_data && data.custom_data.uid;
  if (typeof fromCustom === "string" && fromCustom && !fromCustom.includes("/")) return fromCustom;
  for (const [field, value] of [["paddleSubscriptionId", data.id], ["paddleCustomerId", data.customer_id]]) {
    if (!value) continue;
    const snap = await db.collection("subscriptions").where(field, "==", value).limit(1).get();
    if (!snap.empty) return snap.docs[0].id;
  }
  return null;
}

exports.paddleWebhook = onRequest(
  { region: "europe-west1", secrets: [PADDLE_WEBHOOK_SECRET] },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).send("POST only");
      return;
    }
    if (!verifyPaddleSignature(req.get("paddle-signature"), req.rawBody, PADDLE_WEBHOOK_SECRET.value())) {
      logger.warn("Paddle webhook: hibás aláírás");
      res.status(401).send("invalid signature");
      return;
    }
    const event = req.body || {};
    const type = String(event.event_type || "");
    const data = event.data || {};
    try {
      if (!type.startsWith("subscription.")) {
        res.status(200).send("ignored");
        return;
      }
      // Csapat előfizetés (custom_data.teamId, vagy ismert előfizetés) vagy
      // személyes.
      let ref = null;
      let teamFields = {};
      let teamId = data.custom_data && data.custom_data.teamId;
      if (!teamId && data.id) {
        const t = await db.collection("teams").where("paddleSubscriptionId", "==", data.id).limit(1).get();
        if (!t.empty) teamId = t.docs[0].id;
      }
      if (typeof teamId === "string" && teamId && !teamId.includes("/")) {
        ref = db.doc(`teams/${teamId}`);
        const qty = data.items && data.items[0] && data.items[0].quantity;
        if (Number.isFinite(qty)) teamFields = { seats: qty };
      } else {
        const uid = await uidForPaddle(data);
        if (uid) ref = subRef(uid);
      }
      if (!ref) {
        logger.error("Paddle webhook: ismeretlen felhasználó", { subscription: data.id, customer: data.customer_id });
        res.status(200).send("unknown user");
        return;
      }
      const uid = ref.id;
      const occurred = Date.parse(event.occurred_at || "") || Date.now();
      const applied = await db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        const cur = snap.exists ? snap.data() : {};
        // A Paddle nem garantál sorrendet: régebbi eseményt nem írunk rá
        // újabbra (ugyanannál az előfizetésnél).
        const last = tiers.toMillis(cur.paddleEventAt) || 0;
        if (cur.paddleSubscriptionId === data.id && occurred < last) return false;
        // Más (régi, lezárt) előfizetés eseménye nem írja felül az élőt.
        if (cur.paddleSubscriptionId && cur.paddleSubscriptionId !== data.id &&
            ["active", "trialing", "past_due"].includes(cur.paddleStatus) &&
            !["active", "trialing", "past_due"].includes(data.status)) {
          return false;
        }
        tx.set(ref, {
          ...toFirestoreTimes(subscriptionFromPaddle(data)),
          ...teamFields,
          paddleEventAt: Timestamp.fromMillis(occurred),
          updatedAt: FieldValue.serverTimestamp(),
        }, { merge: true });
        return true;
      });
      logger.info(`Paddle ${type}: ${uid} ${data.status}`, { applied });
      res.status(200).send("ok");
    } catch (e) {
      logger.error("Paddle webhook hiba", { error: `${e.message}` });
      // 5xx: a Paddle később újraküldi.
      res.status(500).send("error");
    }
  },
);


// ---------------------------------------------------------------------------
// Csapatok (Team csomag).
//
// `teams/{teamId}`: { name, ownerId, members[uid], roles{uid: owner|admin|
//   member}, memberInfo{uid:{name,email}}, seats (fizetett helyek, min. 2),
//   tier, tierUntil (a csapat előfizetése, Paddle-ből), storageBytes,
//   quotaFull, paddle* mezők }. Csak ezek a függvények írják.
// `teamInvites/{id}`: { teamId, teamName, email, invitedBy, invitedByName,
//   status: pending | accepted | declined | revoked }.
// A tagok `subscriptions/{uid}` dokumentumában: teamId, teamRole, teamTier,
//   teamTierUntil, teamQuotaFull (tükrözés; az érvényes csomag a saját és a
//   csapaté közül a magasabb).
// Csapatprojekt: `projects/{id}.teamId`; a csapat minden tagja tagja. A
// személyes projektek (teamId nélkül) a csapat elől rejtve maradnak, az admin
// sem látja őket.
// ---------------------------------------------------------------------------

const TEAM_ROLES = ["owner", "admin", "member"];

/** A hívó csapata; [roles] megadásakor ellenőrzi a szerepkörét is. */
async function teamOf(uid, roles = null) {
  const sub = await subscriptionOf(uid);
  if (!sub.teamId) throw new HttpsError("failed-precondition", "no-team");
  const ref = db.doc(`teams/${sub.teamId}`);
  const snap = await ref.get();
  if (!snap.exists || !(snap.get("members") || []).includes(uid)) {
    throw new HttpsError("failed-precondition", "no-team");
  }
  const role = (snap.get("roles") || {})[uid] || "member";
  if (roles && !roles.includes(role)) throw new HttpsError("permission-denied", "role");
  return { ref, snap, role };
}

/** A csapat csomagjának tükrözése a tagok előfizetésére. */
async function mirrorTeam(teamSnap, uids = null) {
  const d = teamSnap.data() || {};
  const valid = tiers.validTier(d.tier, d.tierUntil, Date.now());
  const roles = d.roles || {};
  const batch = db.batch();
  for (const uid of uids || d.members || []) {
    batch.set(subRef(uid), {
      teamId: teamSnap.id,
      teamRole: roles[uid] || "member",
      teamTier: valid === "free" ? "free" : d.tier,
      teamTierUntil: valid === "free" ? null : (d.tierUntil || null),
      teamQuotaFull: d.quotaFull === true,
    }, { merge: true });
  }
  await batch.commit();
}

function clearTeamFields() {
  return {
    teamId: FieldValue.delete(),
    teamRole: FieldValue.delete(),
    teamTier: FieldValue.delete(),
    teamTierUntil: FieldValue.delete(),
    teamQuotaFull: FieldValue.delete(),
  };
}

/** A csapat változásakor (előfizetés, szerepkör, kvóta) tükrözés a tagokra. */
exports.onTeamWritten = onDocumentWritten(
  { document: "teams/{teamId}", region: "europe-west1" },
  async (event) => {
    if (!event.data.after.exists) return;
    const b = event.data.before.exists ? event.data.before.data() : {};
    const a = event.data.after.data();
    const keys = ["tier", "quotaFull", "roles", "members"];
    const changed = keys.some((k) => JSON.stringify(b[k]) !== JSON.stringify(a[k])) ||
      tiers.toMillis(b.tierUntil) !== tiers.toMillis(a.tierUntil);
    if (!changed) return;
    await mirrorTeam(event.data.after);
    // A tagok helyszáma Paddle-ben (arányos számlázás).
    if (JSON.stringify(b.members) !== JSON.stringify(a.members)) {
      await syncTeamSeats(event.params.teamId).catch((e) =>
        logger.error("Helyszám frissítési hiba", { error: `${e.message}` }));
    }
  },
);

/**
 * A fizetett helyek száma = a tagok száma (legalább 2). Élő Paddle
 * előfizetésnél azonnali, arányos (prorated) módosítás.
 */
async function syncTeamSeats(teamId) {
  const ref = db.doc(`teams/${teamId}`);
  const snap = await ref.get();
  if (!snap.exists) return;
  const want = Math.max(tiers.TEAM_MIN_SEATS, (snap.get("members") || []).length);
  if (snap.get("seats") === want) return;
  const subId = snap.get("paddleSubscriptionId");
  if (subId && PADDLE_ACTIVE.includes(snap.get("paddleStatus")) && snap.get("paddlePriceId")) {
    await paddleApi("PATCH", `/subscriptions/${subId}`, {
      items: [{ price_id: snap.get("paddlePriceId"), quantity: want }],
      proration_billing_mode: "prorated_immediately",
    });
  }
  const t = tiers.TIERS.team;
  await ref.update({
    seats: want,
    quotaFull: (snap.get("storageBytes") || 0) >= t.storageQuotaBytes * want - t.maxFileBytes,
  });
}

/** Csapatprojekt: a csapat minden tagja tag lesz (a tulajdonos marad). */
async function shareWithTeam(projectRef, teamId, ownerId) {
  const team = await db.doc(`teams/${teamId}`).get();
  if (!team.exists || !(team.get("members") || []).includes(ownerId)) {
    await projectRef.update({ teamId: FieldValue.delete() });
    return;
  }
  const info = team.get("memberInfo") || {};
  const snap = await projectRef.get();
  const members = [...new Set([...(snap.get("members") || []), ...(team.get("members") || [])])];
  const memberInfo = {};
  for (const m of members) if (info[m]) memberInfo[`memberInfo.${m}`] = info[m];
  await projectRef.update({ members, ...memberInfo });
  await syncAccess(projectRef.id, members);
}

/** Csapat létrehozása (a hívó lesz a tulajdonos). */
exports.createTeam = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const name = String((req.data || {}).name || "").trim().slice(0, 80);
  if (!name) throw new HttpsError("invalid-argument", "name");
  const sub = await subscriptionOf(uid);
  if (sub.teamId) {
    const old = await db.doc(`teams/${sub.teamId}`).get();
    if (old.exists && (old.get("members") || []).includes(uid)) {
      throw new HttpsError("already-exists", "already-in-team");
    }
  }
  const me = await memberInfoOf(uid);
  const ref = db.collection("teams").doc();
  await ref.set({
    name,
    ownerId: uid,
    members: [uid],
    roles: { [uid]: "owner" },
    memberInfo: { [uid]: { name: me.name, email: me.email } },
    seats: tiers.TEAM_MIN_SEATS,
    tier: "free",
    tierUntil: null,
    storageBytes: 0,
    quotaFull: false,
    createdAt: FieldValue.serverTimestamp(),
  });
  await mirrorTeam(await ref.get(), [uid]);
  return { teamId: ref.id };
});

/** Tag meghívása e-mail címmel (tulajdonos vagy admin). */
exports.inviteToTeam = onCall({ region: "europe-west1", secrets: [SMTP_URI] }, async (req) => {
  const uid = requireUid(req);
  const email = normalizeEmail((req.data || {}).email);
  const { snap: team } = await teamOf(uid, ["owner", "admin"]);
  const info = team.get("memberInfo") || {};
  if (Object.values(info).some((m) => m && m.email === email)) {
    throw new HttpsError("already-exists", "already-member");
  }
  const pending = await db.collection("teamInvites")
    .where("teamId", "==", team.id).where("email", "==", email)
    .where("status", "==", "pending").limit(1).get();
  const me = await memberInfoOf(uid);
  const inviter = me.name || me.email;
  const ref = pending.empty ? db.collection("teamInvites").doc() : pending.docs[0].ref;
  await ref.set({
    teamId: team.id,
    teamName: team.get("name") || "",
    email,
    invitedBy: uid,
    invitedByName: inviter,
    status: "pending",
    createdAt: FieldValue.serverTimestamp(),
  }, { merge: true });
  const existing = await userByEmail(email);
  if (existing) {
    const hu = ((await memberInfoOf(existing.uid)).locale || "hu").startsWith("hu");
    await notify(existing.uid, {
      title: hu ? "Csapat meghívó" : "Team invitation",
      body: hu
        ? `${inviter} meghívott a(z) „${team.get("name")}” csapatba. Elfogadás: Beállítások → Csapat.`
        : `${inviter} invited you to the "${team.get("name")}" team. Accept it under Settings → Team.`,
      kind: "system",
    });
  }
  let mailed = false;
  try {
    await sendMail({
      to: email,
      subject: `${inviter} meghívott az Alpha Plus „${team.get("name")}” csapatába`,
      text: `Szia!\n\n${inviter} meghívott az Alpha Plus „${team.get("name")}” csapatába.\n` +
        `Jelentkezz be (vagy regisztrálj) ezzel az e-mail címmel: ${appUrl()}/settings/team\n`,
    });
    mailed = true;
  } catch (e) {
    logger.warn("Csapat meghívó e-mail hiba", { error: `${e.message}` });
  }
  return { inviteId: ref.id, registered: !!existing, mailed };
});

/** Függő csapatmeghívó visszavonása (tulajdonos vagy admin). */
exports.revokeTeamInvite = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const { snap: team } = await teamOf(uid, ["owner", "admin"]);
  const ref = db.doc(`teamInvites/${cleanId((req.data || {}).inviteId, "inviteId")}`);
  const snap = await ref.get();
  if (!snap.exists || snap.get("teamId") !== team.id) throw new HttpsError("not-found", "invite");
  if (snap.get("status") === "pending") await ref.update({ status: "revoked" });
  return { ok: true };
});

/** Csapatmeghívó elfogadása vagy elutasítása. */
exports.respondToTeamInvite = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const accept = data.accept === true;
  const ref = db.doc(`teamInvites/${cleanId(data.inviteId, "inviteId")}`);
  const myEmail = String(req.auth.token.email || "").toLowerCase();
  const invite = await ref.get();
  if (!invite.exists) throw new HttpsError("not-found", "invite");
  if (invite.get("email") !== myEmail) throw new HttpsError("permission-denied", "wrong-email");
  if (invite.get("status") !== "pending") throw new HttpsError("failed-precondition", invite.get("status"));
  if (!accept) {
    await ref.update({ status: "declined", respondedAt: FieldValue.serverTimestamp() });
    return { teamId: null };
  }
  const sub = await subscriptionOf(uid);
  if (sub.teamId && sub.teamId !== invite.get("teamId")) {
    const old = await db.doc(`teams/${sub.teamId}`).get();
    if (old.exists && (old.get("members") || []).includes(uid)) {
      throw new HttpsError("already-exists", "already-in-team");
    }
  }
  const teamRef = db.doc(`teams/${invite.get("teamId")}`);
  const me = await memberInfoOf(uid);
  await db.runTransaction(async (tx) => {
    const team = await tx.get(teamRef);
    if (!team.exists) throw new HttpsError("not-found", "team");
    tx.update(teamRef, {
      members: FieldValue.arrayUnion(uid),
      [`roles.${uid}`]: "member",
      [`memberInfo.${uid}`]: { name: me.name, email: me.email || myEmail },
    });
    tx.update(ref, { status: "accepted", respondedBy: uid, respondedAt: FieldValue.serverTimestamp() });
  });
  // A csapat projektjeibe is bekerül.
  const projects = await db.collection("projects").where("teamId", "==", teamRef.id).get();
  for (const p of projects.docs) {
    const members = [...new Set([...(p.get("members") || []), uid])];
    await p.ref.update({ members, [`memberInfo.${uid}`]: { name: me.name, email: me.email || myEmail } });
    await syncAccess(p.id, members);
  }
  return { teamId: teamRef.id };
});

/**
 * Tag eltávolítása (tulajdonos/admin), vagy kilépés (saját magát). A
 * távozó csapatprojektjeit az átvevő kapja meg (alapból a műveletet végző
 * admin, kilépéskor a csapat tulajdonosa); a távozó kikerül a
 * csapatprojektekből. A személyes projektjei nála maradnak.
 */
exports.removeTeamMember = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const target = data.uid ? cleanId(data.uid, "uid") : uid;
  const leaving = target === uid;
  const { ref: teamRef, snap: team, role } = await teamOf(uid, leaving ? null : ["owner", "admin"]);
  const roles = team.get("roles") || {};
  if (!(team.get("members") || []).includes(target)) throw new HttpsError("not-found", "member");
  if (roles[target] === "owner") throw new HttpsError("failed-precondition", "owner");
  if (!leaving && role === "admin" && roles[target] === "admin") {
    throw new HttpsError("permission-denied", "role");
  }
  let heir = data.takeoverBy ? cleanId(data.takeoverBy, "takeoverBy") : (leaving ? team.get("ownerId") : uid);
  if (!(team.get("members") || []).includes(heir) || heir === target ||
      !["owner", "admin"].includes(roles[heir])) {
    heir = team.get("ownerId");
  }
  const heirInfo = (team.get("memberInfo") || {})[heir] || null;

  const projects = await db.collection("projects").where("teamId", "==", teamRef.id).get();
  for (const p of projects.docs) {
    const members = (p.get("members") || []).filter((m) => m !== target);
    const update = { members, [`memberInfo.${target}`]: FieldValue.delete() };
    if (p.get("ownerId") === target) {
      update.ownerId = heir;
      if (!members.includes(heir)) members.push(heir);
      if (heirInfo) update[`memberInfo.${heir}`] = heirInfo;
    }
    await p.ref.update(update);
    await syncAccess(p.id, members);
    // A távozó privát jegyzetei a csapatprojektben nála maradnak, de a
    // projekthez már nem fér hozzá; ezeket az átvevő kapja meg.
    const priv = await db.collection("notes").where("projectId", "==", p.id)
      .where("private", "==", true).where("createdBy", "==", target).get();
    for (const n of priv.docs) await n.ref.update({ access: [heir], createdBy: heir });
  }
  await teamRef.update({
    members: FieldValue.arrayRemove(target),
    [`roles.${target}`]: FieldValue.delete(),
    [`memberInfo.${target}`]: FieldValue.delete(),
  });
  await subRef(target).set({ ...clearTeamFields(), updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  // A taglétszám-változást az onTeamWritten viszi át a Paddle-be.
  return { ok: true, takeoverBy: heir, projects: projects.docs.filter((p) => p.get("ownerId") === target).length };
});

/** Szerepkör módosítása (csak a tulajdonos): admin | member. */
exports.setTeamRole = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const target = cleanId(data.uid, "uid");
  const role = String(data.role || "");
  if (!["admin", "member"].includes(role)) throw new HttpsError("invalid-argument", "role");
  const { ref, snap } = await teamOf(uid, ["owner"]);
  if (!(snap.get("members") || []).includes(target) || target === uid) {
    throw new HttpsError("not-found", "member");
  }
  await ref.update({ [`roles.${target}`]: role });
  return { ok: true };
});

/** A csapat átnevezése (tulajdonos vagy admin). */
exports.renameTeam = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const name = String((req.data || {}).name || "").trim().slice(0, 80);
  if (!name) throw new HttpsError("invalid-argument", "name");
  const { ref } = await teamOf(uid, ["owner", "admin"]);
  await ref.update({ name });
  return { ok: true };
});

/**
 * A csapat megszüntetése (csak a tulajdonos, élő előfizetés nélkül). A
 * csapatprojektek a tulajdonosuknál maradnak, csak a csapatjelzés kerül le.
 */
exports.deleteTeam = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const { ref, snap } = await teamOf(uid, ["owner"]);
  if (PADDLE_ACTIVE.includes(snap.get("paddleStatus"))) {
    throw new HttpsError("failed-precondition", "active-subscription");
  }
  const projects = await db.collection("projects").where("teamId", "==", ref.id).get();
  for (const p of projects.docs) await p.ref.update({ teamId: FieldValue.delete() });
  const batch = db.batch();
  for (const m of snap.get("members") || []) batch.set(subRef(m), clearTeamFields(), { merge: true });
  batch.delete(ref);
  await batch.commit();
  return { ok: true };
});

// ---------------------------------------------------------------------------
// Tevékenységnapló megőrzése csomagonként (a projekt tulajdonosáé dönt):
// Free 30, Pro 90, Team 365 nap. Naponta törli a régebbi bejegyzéseket.
// ---------------------------------------------------------------------------

exports.cleanupActivity = onSchedule(
  { schedule: "every day 03:30", timeZone: "Europe/Budapest", region: "europe-west1", timeoutSeconds: 540 },
  async () => {
    const minDays = Math.min(...Object.values(tiers.TIERS).map((t) => t.activityRetentionDays));
    const cutoff = Timestamp.fromMillis(Date.now() - minDays * 86400000);
    const projectTier = new Map();
    let deleted = 0;
    let last = null;
    for (;;) {
      let q = db.collectionGroup("activity").where("createdAt", "<", cutoff)
        .orderBy("createdAt").limit(400);
      if (last) q = q.startAfter(last);
      const snap = await q.get();
      if (snap.empty) break;
      last = snap.docs[snap.docs.length - 1];
      const batch = db.batch();
      let n = 0;
      for (const d of snap.docs) {
        const project = d.ref.parent.parent;
        if (!project) continue;
        if (!projectTier.has(project.id)) {
          const p = await project.get();
          projectTier.set(project.id, p.exists ? projectOwnerTier(p.data()) : "free");
        }
        const days = tiers.limitsOf(projectTier.get(project.id)).activityRetentionDays;
        const age = Date.now() - (tiers.toMillis(d.get("createdAt")) || 0);
        if (age > days * 86400000) {
          batch.delete(d.ref);
          n++;
        }
      }
      if (n) await batch.commit();
      deleted += n;
    }
    logger.info(`Tevékenységnapló takarítás: ${deleted} bejegyzés törölve`);
  },
);
