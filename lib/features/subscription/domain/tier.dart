/// Előfizetési csomagok és korlátaik – az app példánya.
///
/// Ugyanez a táblázat van a szerveren (functions/tiers.js), és amennyire a
/// szabálynyelv engedi, a firestore.rules / storage.rules fájlokban. Ha itt
/// változik valami, ott is át kell vezetni.
enum Tier {
  free,
  pro,

  /// Csapat csomag (helyenként fizetett, közös kvóta).
  team;

  static Tier parse(Object? value) =>
      values.where((t) => t.name == value).firstOrNull ?? free;

  bool get isPaid => limits.paid;

  TierLimits get limits => TierLimits.of(this);
}

/// Egy csomag korlátai és funkciói. `null` = korlátlan.
class TierLimits {
  const TierLimits({
    required this.paid,
    required this.maxOwnedProjects,
    required this.uploads,
    required this.storageQuotaBytes,
    required this.maxFileBytes,
    required this.maxGuests,
    required this.liveEditing,
    required this.timeExport,
    required this.noteKeySync,
    required this.privateNotes,
    required this.activityRetentionDays,
    required this.releases,
  });

  static const _mb = 1024 * 1024;
  static const _gb = 1024 * _mb;

  static const free = TierLimits(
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
  );

  static const pro = TierLimits(
    paid: true,
    maxOwnedProjects: null,
    uploads: true,
    storageQuotaBytes: 5 * _gb,
    maxFileBytes: 25 * _mb,
    maxGuests: 3,
    liveEditing: true,
    timeExport: true,
    noteKeySync: true,
    privateNotes: false,
    activityRetentionDays: 90,
    releases: true,
  );

  static const team = TierLimits(
    paid: true,
    maxOwnedProjects: null,
    uploads: true,
    storageQuotaBytes: 20 * _gb,
    maxFileBytes: 50 * _mb,
    maxGuests: null,
    liveEditing: true,
    timeExport: true,
    noteKeySync: true,
    privateNotes: true,
    activityRetentionDays: 365,
    releases: true,
  );

  static TierLimits of(Tier tier) => switch (tier) {
    Tier.free => free,
    Tier.pro => pro,
    Tier.team => team,
  };

  /// Fizetős csomag.
  final bool paid;

  /// Saját projektek száma (a fölöttiek csak olvashatók lesznek).
  final int? maxOwnedProjects;

  /// Fájlok csatolása.
  final bool uploads;

  /// A tulajdonos összes csatolmányának mérete (a vendégeké is ide számít).
  final int storageQuotaBytes;

  /// Egy fájl legnagyobb mérete.
  final int maxFileBytes;

  /// Különböző vendégek száma az összes saját projektben együtt.
  final int? maxGuests;

  /// Valós idejű közös jegyzetszerkesztés (a projekt tulajdonosáé dönt).
  final bool liveEditing;

  /// Időkimutatás exportja (CSV, PDF, vágólap).
  final bool timeExport;

  /// Jegyzetzár kulcsának szinkronja (iCloud-kulcskarika, szerveres letét).
  final bool noteKeySync;

  /// Privát jegyzet közös projektben (csak a szerzője látja).
  final bool privateNotes;

  /// A tevékenységnapló megőrzése napokban (a projekt tulajdonosáé dönt).
  final int activityRetentionDays;

  /// Release-ek és roadmap (a projekt tulajdonosának csomagja dönt; a
  /// vendégek is használhatják a fizetős projektben).
  final bool releases;
}

/// A csapat legkisebb fizetett helyszáma.
const teamMinSeats = 2;

const _rank = {Tier.free: 0, Tier.pro: 1, Tier.team: 2};

/// A kettő közül a magasabb csomag.
Tier higherTier(Tier a, Tier b) => _rank[a]! >= _rank[b]! ? a : b;

/// A ténylegesen érvényes csomag: lejárt [until] után már free.
Tier effectiveTier(Tier tier, DateTime? until, {DateTime? now}) {
  if (tier == Tier.free) return Tier.free;
  if (until != null && !until.isAfter(now ?? DateTime.now())) return Tier.free;
  return tier;
}
