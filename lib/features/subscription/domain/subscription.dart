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
    this.teams = const {},
    this.teamTier = Tier.free,
    this.teamTierUntil,
    this.proEver = false,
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

  /// A csapataim és bennük a szerepköröm (`owner`, `admin`, `member`).
  /// Egyszerre több csapatnak is tagja lehetek.
  final Map<String, String> teams;

  /// A legjobb fizetett csapatom csomagja (a szerver tükrözi). Csak a
  /// fiókszintű funkciókhoz számít (pl. kulcsszinkron, időexport); a
  /// személyes projektekre mindig a saját csomag érvényes.
  final Tier teamTier;
  final DateTime? teamTierUntil;

  /// Volt már Pro előfizetése (próbaidőszakot ezután nem kaphat).
  final bool proEver;

  /// A saját előfizetésem szerint érvényes csomag (személyes projektek).
  Tier get ownEffective => effectiveTier(tier, tierUntil);

  /// A csapaton keresztül érvényes csomag.
  Tier get teamEffective => effectiveTier(teamTier, teamTierUntil);

  /// Fiókszintű csomag: a saját és a csapaté közül a jobb.
  Tier get effective => higherTier(ownEffective, teamEffective);

  /// Indíthat 14 napos Pro próbát: még sosem volt próbája vagy Pro
  /// előfizetése, és most nincs saját fizetős csomagja. (A csapattagság
  /// nem zárja ki.)
  bool get canStartTrial => !trialUsed && !proEver && ownEffective == Tier.free;

  /// A csomagot a csapat adja (nem a saját előfizetésem).
  bool get viaTeam =>
      teamEffective != Tier.free &&
      teamEffective == effective &&
      ownEffective != effective;

  TierLimits get limits => effective.limits;

  /// A személyes projektjeimre érvényes korlátok.
  TierLimits get ownLimits => ownEffective.limits;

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
