/**
 * Előfizetési csomagok és korlátaik – a szerver oldali példány.
 *
 * Ugyanez a táblázat van az appban (lib/features/subscription/domain/tier.dart)
 * és – amennyire a szabálynyelv engedi – a firestore.rules és storage.rules
 * fájlokban. Ha itt változik valami, ott is át kell vezetni.
 *
 * `null` = korlátlan.
 */
const MB = 1024 * 1024;
const GB = 1024 * MB;

const TIERS = {
  free: {
    paid: false,
    maxOwnedProjects: 3,
    uploads: false,
    storageQuotaBytes: 0,
    maxFileBytes: 0,
    maxGuests: 0,
    liveEditing: false,
    timeExport: false,
    noteKeySync: false,
    privateNotes: false,
    activityRetentionDays: 30,
    releases: false,
  },
  pro: {
    paid: true,
    maxOwnedProjects: null,
    uploads: true,
    storageQuotaBytes: 5 * GB,
    maxFileBytes: 25 * MB,
    maxGuests: 3,
    liveEditing: true,
    timeExport: true,
    noteKeySync: true,
    privateNotes: false,
    activityRetentionDays: 90,
    releases: true,
  },
  // Csapat csomag: helyenként fizetett, a tárhely a csapaté
  // (storageQuotaBytes helyenként értendő), legalább 2 hely.
  team: {
    paid: true,
    maxOwnedProjects: null,
    uploads: true,
    storageQuotaBytes: 20 * GB,
    maxFileBytes: 50 * MB,
    maxGuests: null,
    liveEditing: true,
    timeExport: true,
    noteKeySync: true,
    privateNotes: true,
    activityRetentionDays: 365,
    releases: true,
  },
};

/** A csapat legkisebb helyszáma. */
const TEAM_MIN_SEATS = 2;

const TIER_NAMES = Object.keys(TIERS);
const TRIAL_DAYS = 14;

function toMillis(value) {
  if (!value) return null;
  if (typeof value.toMillis === "function") return value.toMillis();
  if (value instanceof Date) return value.getTime();
  if (typeof value === "number") return value;
  return null;
}

/**
 * A ténylegesen érvényes csomag: ha a `tierUntil` lejárt (és az óránkénti
 * takarítás még nem állította vissza), akkor már free.
 */
function validTier(tier, until, now) {
  if (!TIERS[tier] || tier === "free") return "free";
  const ms = toMillis(until);
  if (ms != null && ms <= now) return "free";
  return tier;
}

const RANK = { free: 0, pro: 1, team: 2 };

/**
 * A felhasználó érvényes csomagja: a saját (tier/tierUntil) és a csapata
 * által adott (teamTier/teamTierUntil) közül a magasabb.
 */
function effectiveTier(data, now = Date.now()) {
  if (!data) return "free";
  const own = validTier(data.tier, data.tierUntil, now);
  const team = validTier(data.teamTier, data.teamTierUntil, now);
  return RANK[team] > RANK[own] ? team : own;
}

function limitsOf(tier) {
  return TIERS[tier] || TIERS.free;
}

module.exports = {
  TIERS, TIER_NAMES, TRIAL_DAYS, TEAM_MIN_SEATS, MB, GB,
  effectiveTier, validTier, limitsOf, toMillis,
};
