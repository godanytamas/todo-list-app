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
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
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
    expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() + RESET_TTL_MS),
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
  const key = Buffer.from(String(data.key), "base64");
  if (key.length !== 32) throw new HttpsError("invalid-argument", "key");
  const [res] = await kms().encrypt({
    name: kmsKeyName(),
    plaintext: key,
    additionalAuthenticatedData: kmsAad(noteId),
  });
  await ref.set({
    wrapped: Buffer.from(res.ciphertext).toString("base64"),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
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
    for (let i = 0; i < snap.docs.length; i += 400) {
      const batch = db.batch();
      for (const d of snap.docs.slice(i, i + 400)) batch.update(d.ref, { access: members });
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
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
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
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } else {
    inviteRef = pending.docs[0].ref;
    await inviteRef.update({
      projectName: project.get("name") || "",
      resentAt: admin.firestore.FieldValue.serverTimestamp(),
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
      respondedAt: admin.firestore.FieldValue.serverTimestamp(),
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
      [`memberInfo.${uid}`]: admin.firestore.FieldValue.delete(),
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

function accessMap(access) {
  const map = {};
  for (const uid of Array.isArray(access) ? access : []) {
    if (typeof uid === "string" && uid && !/[.#$\[\]/]/.test(uid)) map[uid] = true;
  }
  return map;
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
    await rtdb.ref(`noteAccess/${noteId}`).set(accessMap(after.access));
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
  await liveDb().ref(`noteAccess/${noteId}`).set(accessMap(snap.get("access")));
  return { ok: true };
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
