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
const functionsV1 = require("firebase-functions/v1");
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
  if (!tiers.limitsOf(await accountTierOf(uid)).noteKeySync) {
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

/** A projekt feladatainak, jegyzeteinek és release-einek `access` mezője = a tagok. */
async function syncAccess(projectId, members) {
  for (const name of ["tasks", "notes", "releases"]) {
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
async function checkGuestLimit(ownerId, email, existingUser, project) {
  // Csapatprojektben a vendégek száma korlátlan (a csapat kvótájára), ha a
  // csapat fizet.
  const teamId = project && project.get("teamId");
  if (teamId) {
    const team = await db.doc(`teams/${teamId}`).get();
    if (!teamPaid(team.data())) throw new HttpsError("resource-exhausted", "pro-required");
    return;
  }
  const limits = tiers.limitsOf(await tierOf(ownerId));
  if (limits.maxGuests == null) return;
  if (limits.maxGuests === 0) throw new HttpsError("resource-exhausted", "pro-required");
  const [all, invites] = await Promise.all([
    db.collection("projects").where("ownerId", "==", ownerId).get(),
    db.collection("invites").where("ownerId", "==", ownerId).where("status", "==", "pending").get(),
  ]);
  const projects = all.docs.filter((d) => !d.get("teamId"));
  const personal = new Set(projects.map((d) => d.id));
  const guests = new Set();
  for (const p of projects) {
    for (const m of p.get("members") || []) if (m !== ownerId) guests.add(`uid:${m}`);
  }
  const emails = new Set(invites.docs.filter((d) => personal.has(d.get("projectId"))).map((d) => d.get("email")));
  // A függő meghívók közül azok, akik már tagként is szerepelnek, egynek számítanak.
  for (const p of projects) {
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
  await checkGuestLimit(uid, email, existing, project);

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

/** A saját (nem csapaton keresztüli) érvényes csomag. */
function ownTier(sub, now = Date.now()) {
  return tiers.validTier(sub && sub.tier, sub && sub.tierUntil, now);
}

/** A saját csomag lejárata (free esetén null). */
function ownUntil(sub) {
  return ownTier(sub) === "free" ? null : (sub.tierUntil || null);
}

/** A saját csomag (a személyes projektekre ez vonatkozik). */
async function tierOf(uid) {
  return ownTier(await subscriptionOf(uid));
}

/** Fiókszintű funkciókhoz (pl. jegyzetkulcs szinkron): saját vagy bármely csapat. */
async function accountTierOf(uid) {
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
 * A saját csomag érvényesítése a felhasználó személyes projektjein (a
 * csapatprojektekre a csapat csomagja vonatkozik, lásd applyTeam): tükrözött
 * csomag, csak olvasható projektek, csak olvasó vendégek, élő szerkesztés.
 */
async function applyTier(uid) {
  const sub = await subscriptionOf(uid);
  const tier = ownTier(sub);
  const limits = tiers.limitsOf(tier);
  const all = await db.collection("projects").where("ownerId", "==", uid).get();
  const owned = all.docs.filter((d) => !d.get("teamId"));
  const ms = (d, f) => tiers.toMillis(d.get(f)) || 0;

  // Free csomagban az aktív (nem archivált), legutóbb használt projektek
  // maradnak írhatók, a többi csak olvasható lesz. Semmi nem törlődik.
  const writable = new Set();
  if (limits.maxOwnedProjects == null) {
    owned.forEach((d) => writable.add(d.id));
  } else {
    const ranked = [...owned].sort((a, b) => {
      const arch = (a.get("archived") === true) - (b.get("archived") === true);
      if (arch !== 0) return arch;
      if (!!a.get("readOnly") !== !!b.get("readOnly")) return a.get("readOnly") ? 1 : -1;
      return (ms(b, "updatedAt") || ms(b, "createdAt")) - (ms(a, "updatedAt") || ms(a, "createdAt"));
    });
    ranked.slice(0, limits.maxOwnedProjects).forEach((d) => writable.add(d.id));
  }

  // Vendégkorlát: a korlát fölötti vendégek (a csatlakozás sorrendjében a
  // későbbiek) csak olvasási jogot kapnak, nem kerülnek ki.
  const guests = [];
  const byCreated = [...owned].sort((a, b) => ms(a, "createdAt") - ms(b, "createdAt"));
  for (const p of byCreated) {
    for (const m of p.get("members") || []) if (m !== uid && !guests.includes(m)) guests.push(m);
  }
  const allowed = new Set(limits.maxGuests == null ? guests : guests.slice(0, limits.maxGuests));

  const until = ownUntil(sub);
  for (let i = 0; i < owned.length; i += 400) {
    const batch = db.batch();
    for (const d of owned.slice(i, i + 400)) {
      batch.update(d.ref, {
        ownerTier: tier,
        ownerTierUntil: tier === "free" ? null : until,
        readOnly: !writable.has(d.id),
        readOnlyMembers: (d.get("members") || []).filter((m) => m !== uid && !allowed.has(m)),
      });
    }
    await batch.commit();
  }
  await subRef(uid).set({ ownedProjects: owned.length }, { merge: true });
  await trackUnpaidStorage(subRef(uid), sub, tier !== "free");

  // Élő szerkesztés: fizetős tulajdonosnál teljes, egyébként csak a
  // szerkesztési zár (lásd database.rules.json).
  const rtdb = liveDb();
  for (const project of owned) {
    const notes = await db.collection("notes").where("projectId", "==", project.id).get();
    if (notes.empty) continue;
    const updates = {};
    for (const n of notes.docs) {
      updates[`noteAccess/${n.id}`] = accessMap(n.get("access"), limits.liveEditing);
    }
    await rtdb.ref().update(updates);
  }
  logger.info(`Csomag érvényesítve: ${uid} → ${tier}`, { projects: owned.length });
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
    // Csapatok: a türelmi idő lejárta után a csapatprojektek csak olvashatók
    // lesznek, a tagok a saját csomagjukra esnek vissza (onTeamWritten).
    const teams = await db.collection("teams").where("tierUntil", "<=", Timestamp.now()).get();
    for (const t of teams.docs) {
      if ((t.get("tier") || "free") === "free") continue;
      await t.ref.update({ tier: "free", tierUntil: null, previousTier: t.get("tier"), expiredAt: FieldValue.serverTimestamp() });
    }
  },
);

/** Új projekt: tükrözött csomag, számláló, és free korlát fölött csak olvasható. */
exports.onProjectCreated = onDocumentCreated(
  { document: "projects/{projectId}", region: "europe-west1" },
  async (event) => {
    const ownerId = event.data.get("ownerId");
    if (!ownerId) return;
    // Csapatprojekt: a csapat minden tagja tag lesz, a csapat csomagja dönt.
    const teamId = event.data.get("teamId");
    if (teamId && await shareWithTeam(event.data.ref, teamId, ownerId)) return;
    const sub = await subscriptionOf(ownerId);
    const tier = ownTier(sub);
    const limits = tiers.limitsOf(tier);
    const owned = (await db.collection("projects").where("ownerId", "==", ownerId).get())
      .docs.filter((d) => !d.get("teamId") || d.id === event.data.id);
    // Hányadik személyes projekt ez (létrehozás szerint; egyszerre több
    // létrehozásnál is egyértelmű). A korlát fölötti új projekt csak
    // olvasható; a szabályok ezt normál esetben meg sem engedik.
    const ms = (d) => tiers.toMillis(d.get("createdAt")) || 0;
    const mine = ms(event.data);
    const rank = owned.filter((d) =>
      ms(d) < mine || (ms(d) === mine && d.id <= event.data.id)).length;
    await event.data.ref.update({
      ownerTier: tier,
      ownerTierUntil: ownUntil(sub),
      readOnly: limits.maxOwnedProjects != null && rank > limits.maxOwnedProjects,
    });
    await subRef(ownerId).set({ ownedProjects: owned.length }, { merge: true });
  },
);

exports.onProjectDeleted = onDocumentDeleted(
  { document: "projects/{projectId}", region: "europe-west1" },
  async (event) => {
    const ownerId = event.data.get("ownerId");
    if (!ownerId) return;
    const owned = (await db.collection("projects").where("ownerId", "==", ownerId).get())
      .docs.filter((d) => !d.get("teamId"));
    await subRef(ownerId).set({ ownedProjects: owned.length }, { merge: true });
  },
);

/** 14 napos Pro próba, felhasználónként egyszer. */
exports.startTrial = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const ref = subRef(uid);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const d = snap.exists ? snap.data() : {};
    // Csapattag is kaphat próbát, ha még soha nem volt Pro előfizetése.
    if (d.trialUsed || d.proEver) throw new HttpsError("failed-precondition", "trial-used");
    if (ownTier(d) !== "free") throw new HttpsError("failed-precondition", "already-paid");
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

      // Csapat előfizetés kézzel: {"team": true, "teamId": ...}, vagy
      // teamId nélkül a felhasználó (email/uid) első saját csapata.
      if (body.team === true) {
        let teamId = typeof body.teamId === "string" && !body.teamId.includes("/") ? body.teamId : null;
        if (!teamId) {
          const own = await db.collection("teams").where("ownerId", "==", uid).limit(1).get();
          if (!own.empty) teamId = own.docs[0].id;
        }
        if (!teamId || !(await db.doc(`teams/${teamId}`).get()).exists) {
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
        // A tükrözést és a csapatprojekteket az onTeamWritten is elvégzi; itt
        // azonnal, hogy a válasz már a végállapotot tükrözze.
        for (const m of team.members || []) await refreshUserTeams(m);
        await applyTeam(teamId);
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
          if (update.tier === "pro") update.proEver = true;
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

// Feladat csatolmánya (users/{uid}/tasks/{taskId}/…) vagy release
// dokumentuma (users/{uid}/releases/{releaseId}/…).
const TASK_FILE = /^users\/([^/]+)\/(tasks|releases)\/([^/]+)\/[^/]+$/;

/**
 * Kinek a kvótájába számít a feladat csatolmánya / release dokumentuma:
 * csapatprojektben a csapatéba ("team:<id>"), személyes projektben a
 * tulajdonoséba, gyors listán a feltöltőjébe.
 */
async function billingTarget(uploader, docId, kind = "tasks") {
  const doc = await db.doc(`${kind}/${docId}`).get();
  const projectId = doc.exists ? doc.get("projectId") : "";
  if (!projectId) return uploader;
  const project = await db.doc(`projects/${projectId}`).get();
  if (!project.exists) return uploader;
  if (project.get("teamId")) return `team:${project.get("teamId")}`;
  return project.get("ownerId") || uploader;
}

exports.onAttachmentUploaded = onObjectFinalized({ region: "us-east1" }, async (event) => {
  const obj = event.data;
  const m = TASK_FILE.exec(obj.name || "");
  if (!m) return;
  const [, uploader, kind, docId] = m;
  const meta = obj.metadata || {};
  if (meta.billed === "yes") return;
  const size = Number(obj.size) || 0;
  const file = admin.storage().bucket(obj.bucket).file(obj.name);
  const target = await billingTarget(uploader, docId, kind);

  let accepted = meta.billTo === target;
  let billedTeam = "";
  let owner = target;
  if (accepted && target.startsWith("team:")) {
    // Csapat közös kvótája (helyenként 20 GB), csak fizetett csapatnál.
    const teamRef = db.doc(`teams/${target.slice(5)}`);
    const limits = tiers.TIERS.team;
    accepted = await db.runTransaction(async (tx) => {
      const team = await tx.get(teamRef);
      if (!team.exists || !teamPaid(team.data()) || size > limits.maxFileBytes) return false;
      if (!(team.get("members") || []).includes(uploader)) return false;
      const quota = teamQuota(team.get("seats"));
      const used = team.get("storageBytes") || 0;
      if (used + size > quota) return false;
      tx.update(teamRef, {
        storageBytes: FieldValue.increment(size),
        quotaFull: used + size >= quota - limits.maxFileBytes,
      });
      return true;
    });
    billedTeam = teamRef.id;
    owner = "";
  } else if (accepted) {
    accepted = await db.runTransaction(async (tx) => {
      const snap = await tx.get(subRef(target));
      const d = snap.exists ? snap.data() : {};
      const limits = tiers.limitsOf(ownTier(d));
      if (!limits.uploads || size > limits.maxFileBytes) return false;
      const used = d.storageBytes || 0;
      if (used + size > limits.storageQuotaBytes) return false;
      tx.set(subRef(target), { storageBytes: FieldValue.increment(size) }, { merge: true });
      return true;
    });
  }
  if (!accepted) {
    logger.warn(`Csatolmány elutasítva (kvóta/jogosultság): ${obj.name}`, { target, billTo: meta.billTo });
    await file.delete({ ignoreNotFound: true });
    return;
  }
  await file.setMetadata({ metadata: { billed: "yes", billTo: owner || target, billTeam: billedTeam } });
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
      const quota = teamQuota(team.get("seats"));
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
    // A Paddle hibakódja a kliensnek is megy (pl. forbidden = az API kulcs
    // jogosultsága hiányzik), hogy a hibaüzenetből látszódjon az ok.
    throw new HttpsError("internal", "paddle", {
      status: res.status,
      code: (json.error && json.error.code) || null,
    });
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
      const { snap: team } = await teamOf(uid, (req.data || {}).teamId, ["owner"]);
      if (PADDLE_ACTIVE.includes(team.get("paddleStatus"))) {
        throw new HttpsError("already-exists", "already-subscribed");
      }
      // A fizetett helyek: a beállított szám, de legalább a tagok és függő
      // meghívók száma (és legalább 2).
      quantity = Math.max(tiers.TEAM_MIN_SEATS, team.get("seats") || 0, await seatsTaken(team));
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
      const { snap: team } = await teamOf(uid, (req.data || {}).teamId, ["owner"]);
      current = team.data();
    }
    if (!current.paddleCustomerId) throw new HttpsError("failed-precondition", "no-customer");
    const session = await paddleApi("POST", `/customers/${current.paddleCustomerId}/portal-sessions`, {
      subscription_ids: current.paddleSubscriptionId ? [current.paddleSubscriptionId] : [],
    });
    return { url: session.urls.general.overview };
  },
);

/**
 * Csomagváltás arányos jóváírással (prorated_immediately):
 * - saját előfizetés: pro.monthly ↔ pro.yearly;
 * - csapat (teamId, csak a tulajdonos): team.monthly ↔ team.yearly (a
 *   helyek száma marad), vagy Team → Pro (plan: pro.*): az előfizetés a
 *   tulajdonos saját Pro előfizetése lesz, a csapat csomagja megszűnik.
 */
exports.changePlan = onCall(
  { region: "europe-west1", secrets: [PADDLE_API_KEY] },
  async (req) => {
    const uid = requireUid(req);
    const data = req.data || {};
    const plan = String(data.plan || "");
    const price = paddlePrices()[plan];
    if (!price || !price.priceId) throw new HttpsError("invalid-argument", "plan");
    if (!data.teamId) {
      const cur = await subscriptionOf(uid);
      if (price.tier !== "pro" || cur.source !== "paddle" || !cur.paddleSubscriptionId ||
          !PADDLE_ACTIVE.includes(cur.paddleStatus)) {
        throw new HttpsError("failed-precondition", "no-subscription");
      }
      if (cur.paddlePriceId === price.priceId) throw new HttpsError("already-exists", "same-plan");
      await paddleApi("PATCH", `/subscriptions/${cur.paddleSubscriptionId}`, {
        items: [{ price_id: price.priceId, quantity: 1 }],
        proration_billing_mode: "prorated_immediately",
      });
      return { ok: true };
    }
    const { ref, snap: team } = await teamOf(uid, data.teamId, ["owner"]);
    const subId = team.get("paddleSubscriptionId");
    if (!subId || !PADDLE_ACTIVE.includes(team.get("paddleStatus"))) {
      throw new HttpsError("failed-precondition", "no-subscription");
    }
    if (price.tier === "team") {
      if (team.get("paddlePriceId") === price.priceId) throw new HttpsError("already-exists", "same-plan");
      await paddleApi("PATCH", `/subscriptions/${subId}`, {
        items: [{ price_id: price.priceId, quantity: Math.max(tiers.TEAM_MIN_SEATS, team.get("seats") || 0) }],
        proration_billing_mode: "prorated_immediately",
      });
      return { ok: true };
    }
    // Team → Pro: a saját élő Pro mellé nem lehet.
    const cur = await subscriptionOf(uid);
    if (cur.source === "paddle" && PADDLE_ACTIVE.includes(cur.paddleStatus)) {
      throw new HttpsError("already-exists", "already-subscribed");
    }
    const t = team.data();
    const paddleFields = ["paddleSubscriptionId", "paddleStatus", "paddlePriceId", "paddleEventAt",
      "currentPeriodEnd", "cancelAtPeriodEnd"];
    // Előbb a csapatról vesszük le az előfizetést, hogy a közben érkező
    // webhook már a felhasználóhoz kerüljön.
    const cleared = { tier: "free", tierUntil: null, source: "switched-to-pro" };
    for (const f of paddleFields) cleared[f] = FieldValue.delete();
    await ref.update(cleared);
    try {
      await paddleApi("PATCH", `/subscriptions/${subId}`, {
        items: [{ price_id: price.priceId, quantity: 1 }],
        custom_data: { uid },
        proration_billing_mode: "prorated_immediately",
      });
    } catch (e) {
      const restore = { tier: t.tier, tierUntil: t.tierUntil || null, source: t.source || "paddle" };
      for (const f of paddleFields) if (t[f] !== undefined) restore[f] = t[f];
      await ref.update(restore);
      throw e;
    }
    await subRef(uid).set({
      source: "paddle",
      tier: "pro",
      tierUntil: t.tierUntil || null,
      paddleSubscriptionId: subId,
      paddleStatus: t.paddleStatus,
      paddlePriceId: price.priceId,
      paddleCustomerId: t.paddleCustomerId || cur.paddleCustomerId || null,
      currentPeriodEnd: t.currentPeriodEnd || null,
      cancelAtPeriodEnd: false,
      proEver: true,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    return { ok: true, switchedToPro: true };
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
        const fields = toFirestoreTimes(subscriptionFromPaddle(data));
        // Volt már Pro előfizetése: próbát később sem kaphat.
        if (!teamId && fields.tier === "pro") fields.proEver = true;
        tx.set(ref, {
          ...fields,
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
//   member}, memberInfo{uid:{name,email}}, seats (fizetett helyek, min. 2;
//   a tulajdonos állítja, Paddle-ben ez a mennyiség), tier, tierUntil (a
//   csapat előfizetése), storageBytes, quotaFull, unpaidSince, paddle* }.
//   Csak ezek a függvények írják.
// `teamInvites/{id}`: { teamId, teamName, email, invitedBy, invitedByName,
//   status: pending | accepted | declined | revoked }. A függő meghívó
//   foglal egy helyet.
// Egy felhasználó több csapatnak is tagja lehet. A tagok
//   `subscriptions/{uid}` dokumentumán: teams{teamId: role}, és az
//   összesített teamTier / teamTierUntil (a legjobb fizetett csapat; ez csak a
//   fiókszintű funkciókhoz kell, pl. időkimutatás export).
// A saját (Pro) előfizetés és a csapattagság külön kezelendő: a csapat
//   csomagja csak a csapatprojektekre vonatkozik, a személyes projektekre a
//   saját csomag.
// Csapatprojekt: `projects/{id}.teamId`; a csapat minden tagja tagja. A
// személyes projektek (teamId nélkül) a csapat elől rejtve maradnak, az admin
// sem látja őket.
// ---------------------------------------------------------------------------

const TEAM_ROLES = ["owner", "admin", "member"];

/** A csapat fizetett Team csomagban van (a türelmi időt is beleértve). */
function teamPaid(d, now = Date.now()) {
  return !!d && tiers.validTier(d.tier, d.tierUntil, now) === "team";
}

/** A hívó egy csapata; [roles] megadásakor a szerepkörét is ellenőrzi. */
async function teamOf(uid, teamId, roles = null) {
  const ref = db.doc(`teams/${cleanId(teamId, "teamId")}`);
  const snap = await ref.get();
  if (!snap.exists || !(snap.get("members") || []).includes(uid)) {
    throw new HttpsError("not-found", "team");
  }
  const role = snap.get("ownerId") === uid ? "owner" : ((snap.get("roles") || {})[uid] || "member");
  if (roles && !roles.includes(role)) throw new HttpsError("permission-denied", "role");
  return { ref, snap, role };
}

async function pendingTeamInvites(teamId) {
  return (await db.collection("teamInvites").where("teamId", "==", teamId)
    .where("status", "==", "pending").get()).docs;
}

/** Foglalt helyek: tagok + függő meghívók. */
async function seatsTaken(teamSnap) {
  return (teamSnap.get("members") || []).length + (await pendingTeamInvites(teamSnap.id)).length;
}

function teamQuota(seats) {
  return tiers.TIERS.team.storageQuotaBytes * Math.max(tiers.TEAM_MIN_SEATS, seats || 0);
}

/**
 * A felhasználó csapatainak tükrözése az előfizetésére: teams{id: role} és
 * az összesített teamTier / teamTierUntil.
 */
async function refreshUserTeams(uid) {
  const snap = await db.collection("teams").where("members", "array-contains", uid).get();
  const teams = {};
  let best = null; // ezredmásodperc, Infinity = lejárat nélkül
  for (const t of snap.docs) {
    teams[t.id] = t.get("ownerId") === uid ? "owner" : ((t.get("roles") || {})[uid] || "member");
    if (teamPaid(t.data())) {
      const u = tiers.toMillis(t.get("tierUntil"));
      const v = u == null ? Infinity : u;
      if (best == null || v > best) best = v;
    }
  }
  // Törölt fiók (vagy aki sosem volt csapatban): nem hozunk létre üres
  // előfizetés dokumentumot.
  if (!snap.size && !(await subRef(uid).get()).exists) return;
  await subRef(uid).set({
    teams,
    teamTier: best == null ? "free" : "team",
    teamTierUntil: best == null || best === Infinity ? null : Timestamp.fromMillis(best),
    // Az egycsapatos változat mezői (r68).
    teamId: FieldValue.delete(),
    teamRole: FieldValue.delete(),
    teamQuotaFull: FieldValue.delete(),
  }, { merge: true });
}

/**
 * A csapat csomagjának érvényesítése a csapatprojekteken: fizetett csapatnál
 * írhatók (élő szerkesztéssel), egyébként a türelmi idő után csak
 * olvashatók. A tárhely 90 napos számlálója is itt indul / áll le.
 */
async function applyTeam(teamId) {
  const teamRef = db.doc(`teams/${teamId}`);
  const team = await teamRef.get();
  if (!team.exists) return;
  const d = team.data();
  const paid = teamPaid(d);
  const projects = await db.collection("projects").where("teamId", "==", teamId).get();
  for (let i = 0; i < projects.docs.length; i += 400) {
    const batch = db.batch();
    for (const p of projects.docs.slice(i, i + 400)) {
      batch.update(p.ref, {
        ownerTier: paid ? "team" : "free",
        ownerTierUntil: paid ? (d.tierUntil || null) : null,
        readOnly: !paid,
        readOnlyMembers: [],
      });
    }
    await batch.commit();
  }
  const rtdb = liveDb();
  for (const p of projects.docs) {
    const notes = await db.collection("notes").where("projectId", "==", p.id).get();
    if (notes.empty) continue;
    const updates = {};
    for (const n of notes.docs) updates[`noteAccess/${n.id}`] = accessMap(n.get("access"), paid);
    await rtdb.ref().update(updates);
  }
  await trackUnpaidStorage(teamRef, d, paid);
}

/** A nem fizetett tárhely 90 napos számlálója (lásd cleanupUnpaidStorage). */
async function trackUnpaidStorage(ref, d, paid) {
  if (paid && d.unpaidSince) {
    await ref.set({ unpaidSince: FieldValue.delete(), storageWarnedAt: FieldValue.delete() }, { merge: true });
  } else if (!paid && !d.unpaidSince && (d.storageBytes || 0) > 0) {
    await ref.set({ unpaidSince: FieldValue.serverTimestamp() }, { merge: true });
  }
}

/** A csapat változásakor: tükrözés a tagokra, csapatprojektek érvényesítése. */
exports.onTeamWritten = onDocumentWritten(
  { document: "teams/{teamId}", region: "europe-west1" },
  async (event) => {
    const b = event.data.before.exists ? event.data.before.data() : {};
    const a = event.data.after.exists ? event.data.after.data() : {};
    const changed = (k) => JSON.stringify(b[k] === undefined ? null : b[k]) !==
      JSON.stringify(a[k] === undefined ? null : a[k]);
    const tierChanged = (b.tier || "free") !== (a.tier || "free") ||
      tiers.toMillis(b.tierUntil) !== tiers.toMillis(a.tierUntil) ||
      event.data.before.exists !== event.data.after.exists;
    if (tierChanged || changed("members") || changed("roles") || changed("ownerId")) {
      const uids = new Set([...(b.members || []), ...(a.members || [])]);
      for (const uid of uids) await refreshUserTeams(uid);
    }
    if (tierChanged && event.data.after.exists) await applyTeam(event.params.teamId);
  },
);

/** Csapatprojekt: a csapat minden tagja tag lesz (a tulajdonos marad). */
async function shareWithTeam(projectRef, teamId, ownerId) {
  const team = await db.doc(`teams/${teamId}`).get();
  if (!team.exists || !(team.get("members") || []).includes(ownerId)) {
    await projectRef.update({ teamId: FieldValue.delete() });
    return false;
  }
  const info = team.get("memberInfo") || {};
  const snap = await projectRef.get();
  const members = [...new Set([...(snap.get("members") || []), ...(team.get("members") || [])])];
  const memberInfo = {};
  for (const m of members) if (info[m]) memberInfo[`memberInfo.${m}`] = info[m];
  const paid = teamPaid(team.data());
  await projectRef.update({
    members,
    ...memberInfo,
    ownerTier: paid ? "team" : "free",
    ownerTierUntil: paid ? (team.get("tierUntil") || null) : null,
    readOnly: !paid,
    readOnlyMembers: [],
  });
  await syncAccess(projectRef.id, members);
  return true;
}

/** Csapat létrehozása (a hívó lesz a tulajdonos). Több csapat is lehet. */
exports.createTeam = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const name = String((req.data || {}).name || "").trim().slice(0, 80);
  if (!name) throw new HttpsError("invalid-argument", "name");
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
  return { teamId: ref.id };
});

/**
 * Tag meghívása e-mail címmel (tulajdonos vagy admin). Csak annyi tag és
 * függő meghívó lehet, ahány hely elő van fizetve.
 */
exports.inviteToTeam = onCall({ region: "europe-west1", secrets: [SMTP_URI] }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const email = normalizeEmail(data.email);
  const { snap: team } = await teamOf(uid, data.teamId, ["owner", "admin"]);
  const info = team.get("memberInfo") || {};
  if (Object.values(info).some((m) => m && m.email === email)) {
    throw new HttpsError("already-exists", "already-member");
  }
  const pending = await pendingTeamInvites(team.id);
  const same = pending.find((d) => d.get("email") === email);
  if (!same && (team.get("members") || []).length + pending.length >= (team.get("seats") || tiers.TEAM_MIN_SEATS)) {
    throw new HttpsError("resource-exhausted", "seats-full");
  }
  const me = await memberInfoOf(uid);
  const inviter = me.name || me.email;
  const ref = same ? same.ref : db.collection("teamInvites").doc();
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
        `Jelentkezz be (vagy regisztrálj) ezzel az e-mail címmel: ${appUrl()}/settings/team\n` +
        "Regisztráció után automatikusan a csapat tagja leszel.\n",
    });
    mailed = true;
  } catch (e) {
    logger.warn("Csapat meghívó e-mail hiba", { error: `${e.message}` });
  }
  return { inviteId: ref.id, registered: !!existing, mailed };
});

/** Függő csapatmeghívó visszavonása (tulajdonos vagy admin); a hely felszabadul. */
exports.revokeTeamInvite = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const ref = db.doc(`teamInvites/${cleanId((req.data || {}).inviteId, "inviteId")}`);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpsError("not-found", "invite");
  await teamOf(uid, snap.get("teamId"), ["owner", "admin"]);
  if (snap.get("status") === "pending") await ref.update({ status: "revoked" });
  return { ok: true };
});

/** Belépés a csapatba (elfogadott meghívó): tag lesz a csapatprojektekben is. */
async function joinTeam(uid, inviteRef, info) {
  const invite = await inviteRef.get();
  const teamRef = db.doc(`teams/${invite.get("teamId")}`);
  await db.runTransaction(async (tx) => {
    const team = await tx.get(teamRef);
    if (!team.exists) throw new HttpsError("not-found", "team");
    tx.update(teamRef, {
      members: FieldValue.arrayUnion(uid),
      [`roles.${uid}`]: "member",
      [`memberInfo.${uid}`]: info,
    });
    tx.update(inviteRef, { status: "accepted", respondedBy: uid, respondedAt: FieldValue.serverTimestamp() });
  });
  const projects = await db.collection("projects").where("teamId", "==", teamRef.id).get();
  for (const p of projects.docs) {
    const members = [...new Set([...(p.get("members") || []), uid])];
    await p.ref.update({ members, [`memberInfo.${uid}`]: info });
    await syncAccess(p.id, members);
  }
  return teamRef.id;
}

/** Csapatmeghívó elfogadása vagy elutasítása. */
exports.respondToTeamInvite = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const ref = db.doc(`teamInvites/${cleanId(data.inviteId, "inviteId")}`);
  const myEmail = String(req.auth.token.email || "").toLowerCase();
  const invite = await ref.get();
  if (!invite.exists) throw new HttpsError("not-found", "invite");
  if (invite.get("email") !== myEmail) throw new HttpsError("permission-denied", "wrong-email");
  if (invite.get("status") !== "pending") throw new HttpsError("failed-precondition", invite.get("status"));
  if (data.accept !== true) {
    await ref.update({ status: "declined", respondedAt: FieldValue.serverTimestamp() });
    return { teamId: null };
  }
  const me = await memberInfoOf(uid);
  const teamId = await joinTeam(uid, ref, { name: me.name, email: me.email || myEmail });
  return { teamId };
});

/**
 * Regisztrációkor a még nem regisztrált e-mail címre szóló függő
 * csapatmeghívók automatikusan aktiválódnak (a hely már foglalt volt).
 */
exports.onUserCreatedJoinTeams = functionsV1.region("europe-west1").auth.user().onCreate(async (user) => {
  const email = String(user.email || "").toLowerCase();
  if (!email) return;
  const invites = await db.collection("teamInvites").where("email", "==", email)
    .where("status", "==", "pending").get();
  for (const inv of invites.docs) {
    try {
      await joinTeam(user.uid, inv.ref, { name: user.displayName || "", email });
    } catch (e) {
      logger.warn("Automatikus csapatcsatlakozás hiba", { invite: inv.id, error: `${e.message}` });
    }
  }
});

/**
 * Tag eltávolítása (tulajdonos/admin), vagy kilépés (saját magát). A
 * távozó csapatprojektjei a csapatnál maradnak: az átvevő (alapból a
 * műveletet végző admin, kilépéskor a csapat tulajdonosa) lesz a
 * tulajdonosuk. A távozó visszaesik a saját csomagjára, a személyes
 * projektjei nála maradnak. A tulajdonos csak a tulajdonjog átadása után
 * léphet ki (vagy megszüntetheti a csapatot).
 */
exports.removeTeamMember = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const target = data.uid ? cleanId(data.uid, "uid") : uid;
  const leaving = target === uid;
  const { ref: teamRef, snap: team, role } = await teamOf(uid, data.teamId, leaving ? null : ["owner", "admin"]);
  const roles = team.get("roles") || {};
  const ownerId = team.get("ownerId");
  if (!(team.get("members") || []).includes(target)) throw new HttpsError("not-found", "member");
  if (target === ownerId) throw new HttpsError("failed-precondition", "owner-must-transfer");
  if (!leaving && role === "admin" && roles[target] === "admin") {
    throw new HttpsError("permission-denied", "role");
  }
  let heir = data.takeoverBy ? cleanId(data.takeoverBy, "takeoverBy") : (leaving ? ownerId : uid);
  if (!(team.get("members") || []).includes(heir) || heir === target ||
      !(heir === ownerId || roles[heir] === "admin")) {
    heir = ownerId;
  }
  const taken = await removeFromTeam(teamRef, team, target, heir);
  return { ok: true, takeoverBy: heir, projects: taken };
});

/**
 * A tag kivétele a csapatból: a csapatprojektjei az átvevőé lesznek, a
 * privát jegyzetei azokban szintén; a csapatprojektekből kikerül. A
 * tükrözött mezőket az onTeamWritten frissíti.
 */
async function removeFromTeam(teamRef, team, target, heir) {
  const heirInfo = (team.get("memberInfo") || {})[heir] || null;
  const projects = await db.collection("projects").where("teamId", "==", teamRef.id).get();
  let taken = 0;
  for (const p of projects.docs) {
    const members = (p.get("members") || []).filter((m) => m !== target);
    const update = { members, [`memberInfo.${target}`]: FieldValue.delete() };
    if (p.get("ownerId") === target) {
      update.ownerId = heir;
      taken++;
      if (!members.includes(heir)) members.push(heir);
      if (heirInfo) update[`memberInfo.${heir}`] = heirInfo;
    }
    await p.ref.update(update);
    await syncAccess(p.id, members);
    // A távozó privát jegyzetei a csapatprojektben az átvevőhöz kerülnek.
    const priv = await db.collection("notes").where("projectId", "==", p.id)
      .where("private", "==", true).where("createdBy", "==", target).get();
    for (const n of priv.docs) await n.ref.update({ access: [heir], createdBy: heir });
  }
  await teamRef.update({
    members: FieldValue.arrayRemove(target),
    [`roles.${target}`]: FieldValue.delete(),
    [`memberInfo.${target}`]: FieldValue.delete(),
  });
  return taken;
}

/** A tulajdonjog átadása egy tagnak (csak a tulajdonos); ő admin lesz. */
exports.transferTeamOwnership = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const target = cleanId(data.uid, "uid");
  const { ref, snap } = await teamOf(uid, data.teamId, ["owner"]);
  if (!(snap.get("members") || []).includes(target) || target === uid) {
    throw new HttpsError("not-found", "member");
  }
  await ref.update({ ownerId: target, [`roles.${target}`]: "owner", [`roles.${uid}`]: "admin" });
  return { ok: true };
});

/** Szerepkör módosítása (csak a tulajdonos): admin | member. */
exports.setTeamRole = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const target = cleanId(data.uid, "uid");
  const role = String(data.role || "");
  if (!["admin", "member"].includes(role)) throw new HttpsError("invalid-argument", "role");
  const { ref, snap } = await teamOf(uid, data.teamId, ["owner"]);
  if (!(snap.get("members") || []).includes(target) || target === snap.get("ownerId")) {
    throw new HttpsError("not-found", "member");
  }
  await ref.update({ [`roles.${target}`]: role });
  return { ok: true };
});

/**
 * A fizetett helyek száma (csak a tulajdonos). Legalább 2, és legalább
 * annyi, ahány tag és függő meghívó van. Élő Paddle előfizetésnél azonnali,
 * arányos (prorated) módosítás.
 */
exports.setTeamSeats = onCall({ region: "europe-west1", secrets: [PADDLE_API_KEY] }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const seats = Number(data.seats);
  const { ref, snap } = await teamOf(uid, data.teamId, ["owner"]);
  if (!Number.isInteger(seats) || seats < tiers.TEAM_MIN_SEATS || seats > 1000) {
    throw new HttpsError("invalid-argument", "seats");
  }
  if (seats < await seatsTaken(snap)) throw new HttpsError("failed-precondition", "seats-in-use");
  const subId = snap.get("paddleSubscriptionId");
  if (subId && PADDLE_ACTIVE.includes(snap.get("paddleStatus")) && snap.get("paddlePriceId")) {
    await paddleApi("PATCH", `/subscriptions/${subId}`, {
      items: [{ price_id: snap.get("paddlePriceId"), quantity: seats }],
      proration_billing_mode: "prorated_immediately",
    });
  }
  const t = tiers.TIERS.team;
  await ref.update({
    seats,
    quotaFull: (snap.get("storageBytes") || 0) >= teamQuota(seats) - t.maxFileBytes,
  });
  return { ok: true, seats };
});

/** A csapat átnevezése (tulajdonos vagy admin). */
exports.renameTeam = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const data = req.data || {};
  const name = String(data.name || "").trim().slice(0, 80);
  if (!name) throw new HttpsError("invalid-argument", "name");
  const { ref } = await teamOf(uid, data.teamId, ["owner", "admin"]);
  await ref.update({ name });
  return { ok: true };
});

/**
 * A csapat megszüntetése (csak a tulajdonos, élő előfizetés nélkül). A
 * csapatprojektek a tulajdonosuknál maradnak személyes projektként.
 */
exports.deleteTeam = onCall({ region: "europe-west1" }, async (req) => {
  const uid = requireUid(req);
  const { ref, snap } = await teamOf(uid, (req.data || {}).teamId, ["owner"]);
  if (PADDLE_ACTIVE.includes(snap.get("paddleStatus")) && snap.get("cancelAtPeriodEnd") !== true) {
    throw new HttpsError("failed-precondition", "active-subscription");
  }
  await dissolveTeam(ref);
  return { ok: true };
});

async function dissolveTeam(ref) {
  const projects = await db.collection("projects").where("teamId", "==", ref.id).get();
  const owners = new Set();
  for (const p of projects.docs) {
    await p.ref.update({ teamId: FieldValue.delete() });
    owners.add(p.get("ownerId"));
  }
  for (const inv of await pendingTeamInvites(ref.id)) await inv.ref.update({ status: "revoked" });
  await ref.delete();
  // A volt csapatprojektek személyes projektek lettek: a tulajdonosuk
  // csomagja szerint újra kell érvényesíteni őket.
  for (const o of owners) if (o) await applyTier(o);
}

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

// ---------------------------------------------------------------------------
// Nem fizetett tárhely: ha a saját vagy a csapat csomagja lejár, a feltöltött
// fájlok megmaradnak és letölthetők (újat nem lehet feltölteni). 80 nap után
// értesítés, 90 nap után a fájlok törlődnek. Az `unpaidSince` mezőt az
// applyTier / applyTeam állítja (újra fizetéskor törlődik).
// ---------------------------------------------------------------------------

const STORAGE_WARN_DAYS = 80;
const STORAGE_DELETE_DAYS = 90;

exports.cleanupUnpaidStorage = onSchedule(
  { schedule: "every day 04:00", timeZone: "Europe/Budapest", region: "europe-west1", timeoutSeconds: 540 },
  async () => {
    const now = Date.now();
    const warnAt = Timestamp.fromMillis(now - STORAGE_WARN_DAYS * 86400000);
    const deleteAt = now - STORAGE_DELETE_DAYS * 86400000;
    const users = new Set();
    const teams = new Set();
    const warn = async (uid, hu, name) => notify(uid, {
      title: hu ? "Csatolmányok törlése" : "Attachments will be deleted",
      body: hu
        ? `${name ? `A(z) „${name}” csapat` : "Az előfizetésed"} lejárt, a csatolt fájlok ${STORAGE_DELETE_DAYS - STORAGE_WARN_DAYS} nap múlva törlődnek. Töltsd le őket, vagy fizess elő újra.`
        : `${name ? `The "${name}" team's` : "Your"} subscription has ended; attachments will be deleted in ${STORAGE_DELETE_DAYS - STORAGE_WARN_DAYS} days. Download them or subscribe again.`,
      kind: "system",
    });
    const subs = await db.collection("subscriptions").where("unpaidSince", "<=", warnAt).get();
    for (const d of subs.docs) {
      if (ownTier(d.data()) !== "free" || !(d.get("storageBytes") > 0)) continue;
      if (!d.get("storageWarnedAt")) {
        await warn(d.id, ((await memberInfoOf(d.id)).locale || "hu").startsWith("hu"));
        await d.ref.update({ storageWarnedAt: FieldValue.serverTimestamp() });
      }
      if (tiers.toMillis(d.get("unpaidSince")) <= deleteAt) users.add(d.id);
    }
    const tsnap = await db.collection("teams").where("unpaidSince", "<=", warnAt).get();
    for (const t of tsnap.docs) {
      if (teamPaid(t.data()) || !(t.get("storageBytes") > 0)) continue;
      if (!t.get("storageWarnedAt")) {
        const roles = t.get("roles") || {};
        for (const m of t.get("members") || []) {
          if (m !== t.get("ownerId") && roles[m] !== "admin") continue;
          await warn(m, ((await memberInfoOf(m)).locale || "hu").startsWith("hu"), t.get("name"));
        }
        await t.ref.update({ storageWarnedAt: FieldValue.serverTimestamp() });
      }
      if (tiers.toMillis(t.get("unpaidSince")) <= deleteAt) teams.add(t.id);
    }
    if (!users.size && !teams.size) return;
    const bucket = admin.storage().bucket();
    const [files] = await bucket.getFiles({ prefix: "users/" });
    const byTask = new Map();
    let deleted = 0;
    for (const f of files) {
      const m = TASK_FILE.exec(f.name);
      if (!m) continue;
      const meta = (f.metadata && f.metadata.metadata) || {};
      const hit = meta.billTeam ? teams.has(meta.billTeam) : users.has(meta.billTo);
      if (!hit) continue;
      await f.delete({ ignoreNotFound: true });
      deleted++;
      if (!byTask.has(m[2])) byTask.set(m[2], new Set());
      byTask.get(m[2]).add(f.name);
    }
    // A feladatokból is lekerülnek a törölt csatolmányok.
    for (const [taskId, paths] of byTask) {
      const ref = db.doc(`tasks/${taskId}`);
      const task = await ref.get();
      if (!task.exists) continue;
      const list = (task.get("attachments") || []).filter((a) => !(a && paths.has(a.path)));
      await ref.update({ attachments: list });
    }
    const done = { unpaidSince: FieldValue.delete(), storageWarnedAt: FieldValue.delete(), storageDeletedAt: FieldValue.serverTimestamp() };
    for (const uid of users) await subRef(uid).set(done, { merge: true });
    for (const id of teams) await db.doc(`teams/${id}`).set(done, { merge: true });
    logger.info(`Nem fizetett tárhely törölve: ${deleted} fájl`, { users: users.size, teams: teams.size });
  },
);

// ---------------------------------------------------------------------------
// Fiók törlése: csak akkor, ha a felhasználó előtte maga lemondta az
// előfizetését (a saját és az általa birtokolt csapatokét is; a lemondott,
// de még a periódus végéig futó előfizetés rendben van).
// ---------------------------------------------------------------------------

exports.deleteAccount = onCall({ region: "europe-west1", timeoutSeconds: 300 }, async (req) => {
  const uid = requireUid(req);
  const sub = await subscriptionOf(uid);
  const live = (d) => PADDLE_ACTIVE.includes(d.paddleStatus) && d.cancelAtPeriodEnd !== true;
  if (sub.source === "paddle" && live(sub)) {
    throw new HttpsError("failed-precondition", "cancel-subscription-first");
  }
  const myTeams = await db.collection("teams").where("members", "array-contains", uid).get();
  for (const t of myTeams.docs) {
    if (t.get("ownerId") === uid && live(t.data())) {
      throw new HttpsError("failed-precondition", "cancel-team-subscription-first");
    }
  }
  // Csapatok: tulajdonosként átadja (admin, ha van, különben az első tag),
  // egyedül megszünteti; tagként kilép (a csapatprojektjei a tulajdonosé).
  for (const t of myTeams.docs) {
    const others = (t.get("members") || []).filter((m) => m !== uid);
    if (t.get("ownerId") === uid) {
      if (!others.length) {
        await dissolveTeam(t.ref);
        continue;
      }
      const roles = t.get("roles") || {};
      const heir = others.find((m) => roles[m] === "admin") || others[0];
      await t.ref.update({ ownerId: heir, [`roles.${heir}`]: "owner" });
      await removeFromTeam(t.ref, await t.ref.get(), uid, heir);
    } else {
      await removeFromTeam(t.ref, t, uid, t.get("ownerId"));
    }
  }
  // Projektek: a sajátjai (tartalommal együtt) törlődnek, a többiből kilép.
  const projects = await db.collection("projects").where("members", "array-contains", uid).get();
  for (const p of projects.docs) {
    if (p.get("ownerId") === uid) {
      for (const name of ["tasks", "notes", "releases"]) {
        const docs = await db.collection(name).where("projectId", "==", p.id).get();
        for (const d of docs.docs) await db.recursiveDelete(d.ref);
      }
      await db.recursiveDelete(p.ref);
    } else {
      const members = (p.get("members") || []).filter((m) => m !== uid);
      await p.ref.update({ members, [`memberInfo.${uid}`]: FieldValue.delete() });
      await syncAccess(p.id, members);
    }
  }
  const quick = await db.collection("tasks").where("access", "array-contains", uid).where("projectId", "==", "").get();
  for (const d of quick.docs) await db.recursiveDelete(d.ref);
  const invites = await db.collection("invites").where("ownerId", "==", uid).where("status", "==", "pending").get();
  for (const d of invites.docs) await d.ref.update({ status: "revoked" });
  await admin.storage().bucket().deleteFiles({ prefix: `users/${uid}/` }).catch((e) =>
    logger.warn("Fájltörlési hiba fióktörléskor", { error: `${e.message}` }));
  await db.recursiveDelete(db.doc(`users/${uid}`));
  await subRef(uid).delete();
  await admin.auth().deleteUser(uid);
  logger.info(`Fiók törölve: ${uid}`);
  return { ok: true };
});
