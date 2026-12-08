import 'tier.dart';

/// A felhasználó előfizetése (`subscriptions/{uid}`, csak a szerver írja).
class Subscription {
  const Subscription({
    this.tier = Tier.free,
    this.tierUntil,
    this.source,
    this.trialUsed = false,
    this.trialUntil,
    this.storageBytes = 0,
    this.ownedProjects = 0,
    this.paddleStatus,
    this.cancelAtPeriodEnd = false,
    this.currentPeriodEnd,
    this.hasPaddleCustomer = false,
    this.teamId,
    this.teamRole,
    this.teamTier = Tier.free,
    this.teamTierUntil,
    this.teamQuotaFull = false,
  });

  static const none = Subscription();

  /// A tárolt csomag (lejárat után az óránkénti takarításig még a régi).
  final Tier tier;

  /// Eddig érvényes (null = lejárat nélkül).
  final DateTime? tierUntil;

  /// Honnan jött: `trial`, `manual` (később pl. `paddle`).
  final String? source;

  /// A 14 napos próbát már elhasználta.
  final bool trialUsed;
  final DateTime? trialUntil;

  /// A kvótájába számító csatolmányok összmérete.
  final int storageBytes;

  /// Saját projektek száma (a szerver számolja).
  final int ownedProjects;

  /// A csapatom (ha tagja vagyok egynek) és benne a szerepköröm
  /// (`owner`, `admin`, `member`).
  final String? teamId;
  final String? teamRole;

  /// A csapat csomagja (a szerver tükrözi a csapat dokumentumából).
  final Tier teamTier;
  final DateTime? teamTierUntil;

  /// A csapat közös tárhelye megtelt.
  final bool teamQuotaFull;

  /// A saját előfizetésem szerint érvényes csomag.
  Tier get ownEffective => effectiveTier(tier, tierUntil);

  /// A csapaton keresztül érvényes csomag.
  Tier get teamEffective => effectiveTier(teamTier, teamTierUntil);

  /// A most érvényes csomag: a saját és a csapaté közül a jobb.
  Tier get effective => higherTier(ownEffective, teamEffective);

  /// A csomagot a csapat adja (nem a saját előfizetésem).
  bool get viaTeam =>
      teamEffective != Tier.free &&
      teamEffective == effective &&
      ownEffective != effective;

  TierLimits get limits => effective.limits;

  /// A Paddle előfizetés állapota (active, trialing, past_due, paused,
  /// canceled), ha Paddle-ön keresztül fizet.
  final String? paddleStatus;

  /// Lemondta, a számlázási időszak végén lejár.
  final bool cancelAtPeriodEnd;

  /// A Paddle számlázási időszak vége (megújulás vagy lejárat).
  final DateTime? currentPeriodEnd;

  /// Van Paddle ügyfele (megnyitható az ügyfélportál: számlák, kártya).
  final bool hasPaddleCustomer;

  /// Élő Paddle előfizetés (új fizetés helyett a portálon kezelhető).
  bool get paddleActive =>
      source == 'paddle' &&
      const {'active', 'trialing', 'past_due'}.contains(paddleStatus);

  /// Most éppen a próbaidőszak fut.
  bool get onTrial => source == 'trial' && ownEffective != Tier.free;
}
