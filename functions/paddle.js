/**
 * Paddle Billing segédfüggvények (tisztán, tesztelhetően; a Cloud
 * Functions az index.js-ben vannak). Az időpontok ezredmásodpercek.
 */
const crypto = require("crypto");

/** Fizetési haladék: a megújítás webhookja kicsit késhet. */
const PADDLE_GRACE_MS = 2 * 86400000;

function sameSecret(a, b) {
  const x = Buffer.from(String(a || ""));
  const y = Buffer.from(String(b || ""));
  return x.length === y.length && crypto.timingSafeEqual(x, y);
}

/** A Paddle-Signature fejléc ellenőrzése (HMAC-SHA256, `ts:nyers törzs`). */
function verifyPaddleSignature(header, rawBody, secret, now = Date.now()) {
  if (!header || !rawBody || !secret) return false;
  const parts = Object.create(null);
  const h1 = [];
  for (const kv of String(header).split(";")) {
    const i = kv.indexOf("=");
    if (i < 0) continue;
    const k = kv.slice(0, i).trim();
    const v = kv.slice(i + 1).trim();
    if (k === "h1") h1.push(v);
    else parts[k] = v;
  }
  const ts = Number(parts.ts);
  if (!Number.isFinite(ts) || h1.length === 0) return false;
  // Visszajátszás ellen: legfeljebb 5 perces eltérés.
  if (Math.abs(now / 1000 - ts) > 300) return false;
  const expected = crypto.createHmac("sha256", secret)
    .update(`${parts.ts}:`).update(rawBody).digest("hex");
  return h1.some((sig) => sameSecret(sig, expected));
}

/**
 * Egy Paddle előfizetés állapota → a mi előfizetésünk mezői.
 * active / trialing / past_due: fizetős a számlázási időszak végéig (+haladék);
 * canceled / paused: free.
 */
function subscriptionFromPaddle(data, tierOfPrice = () => null) {
  const priceId = data.items && data.items[0] && data.items[0].price && data.items[0].price.id;
  const tier = tierOfPrice(priceId) || "pro";
  const status = data.status;
  const ends = data.current_billing_period && data.current_billing_period.ends_at;
  const endsMs = ends ? Date.parse(ends) : null;
  const sc = data.scheduled_change || null;
  const base = {
    source: "paddle",
    paddleSubscriptionId: data.id,
    paddleCustomerId: data.customer_id || null,
    paddleStatus: status,
    paddlePriceId: priceId || null,
    cancelAtPeriodEnd: !!(sc && sc.action === "cancel"),
    currentPeriodEnd: endsMs || null,
  };
  if (["active", "trialing", "past_due"].includes(status)) {
    return {
      ...base,
      tier,
      tierUntil: endsMs ? endsMs + PADDLE_GRACE_MS : null,
    };
  }
  return { ...base, tier: "free", tierUntil: null };
}

module.exports = { verifyPaddleSignature, subscriptionFromPaddle, PADDLE_GRACE_MS };
