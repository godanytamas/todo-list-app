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
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        read: false,
      });

      const devices = await userRef.collection("devices").get();
      const tokens = devices.docs.map((d) => d.id);
      if (tokens.length === 0) continue;
      const res = await admin.messaging().sendEachForMulticast({
        tokens,
        notification: { title, body },
        data: { taskId: doc.id },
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
      logger.info(`Emlékeztető kiküldve: ${userRef.id}/${doc.id}`, {
        sent: res.successCount,
        failed: res.failureCount,
        // Eszközönként: platform és hibakód (pl. APNs beállítási hiba).
        results: res.responses.map((r, i) => ({
          platform: devices.docs[i].get("platform") || "?",
          ok: r.success,
          error: r.error ? `${r.error.code}: ${r.error.message}` : null,
        })),
      });
    }
  },
);
