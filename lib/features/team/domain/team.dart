import '../../subscription/domain/tier.dart';

/// Szerepkör a csapatban.
enum TeamRole {
  owner,
  admin,
  member;

  static TeamRole parse(Object? v) =>
      values.where((r) => r.name == v).firstOrNull ?? member;

  /// Tagokat hívhat meg és távolíthat el.
  bool get canManage => this == owner || this == admin;
}

/// A csapat egy tagja.
class TeamMember {
  const TeamMember({
    required this.uid,
    this.name = '',
    this.email = '',
    this.role = TeamRole.member,
  });

  final String uid;
  final String name;
  final String email;
  final TeamRole role;

  String get label => name.isNotEmpty ? name : email;
}

/// Egy csapat (`teams/{id}`; csak a Cloud Functions írja).
class Team {
  const Team({
    required this.id,
    required this.name,
    required this.ownerId,
    this.members = const [],
    this.seats = teamMinSeats,
    this.tier = Tier.free,
    this.tierUntil,
    this.storageBytes = 0,
    this.quotaFull = false,
    this.paddleStatus,
    this.cancelAtPeriodEnd = false,
    this.currentPeriodEnd,
    this.hasPaddleCustomer = false,
  });

  final String id;
  final String name;
  final String ownerId;

  /// A tagok szerepkörrel, a tulajdonos elöl, utána név szerint.
  final List<TeamMember> members;

  /// Fizetett helyek (a tulajdonos állítja, legalább 2; a tagok és a
  /// függő meghívók foglalják).
  final int seats;
  final Tier tier;
  final DateTime? tierUntil;

  /// A csapat közös tárhelyének kihasználtsága.
  final int storageBytes;
  final bool quotaFull;

  final String? paddleStatus;
  final bool cancelAtPeriodEnd;
  final DateTime? currentPeriodEnd;
  final bool hasPaddleCustomer;

  Tier get effective => effectiveTier(tier, tierUntil);

  /// A közös kvóta: 20 GB helyenként.
  int get storageQuotaBytes =>
      Tier.team.limits.storageQuotaBytes *
      (seats < teamMinSeats ? teamMinSeats : seats);

  bool get paddleActive =>
      const {'active', 'trialing', 'past_due'}.contains(paddleStatus);

  TeamRole roleOf(String? uid) =>
      members.where((m) => m.uid == uid).firstOrNull?.role ?? TeamRole.member;

  TeamMember? member(String uid) =>
      members.where((m) => m.uid == uid).firstOrNull;
}

/// Csapatmeghívó (`teamInvites/{id}`; a Cloud Functions írja).
class TeamInvite {
  const TeamInvite({
    required this.id,
    required this.teamId,
    required this.teamName,
    required this.email,
    this.invitedByName = '',
    this.createdAt,
  });

  final String id;
  final String teamId;
  final String teamName;
  final String email;
  final String invitedByName;
  final DateTime? createdAt;
}

/// A csapatműveletek hibái.
enum TeamError {
  alreadyInTeam,
  seatsFull,
  seatsInUse,
  ownerMustTransfer,
  alreadyMember,
  invalidEmail,
  wrongEmail,
  notPending,
  permission,
  activeSubscription,

  /// A Paddle elutasította a kérést (a részletben a hibakódja).
  paddle,
  other,
}

class TeamException implements Exception {
  const TeamException(this.error, [this.detail = '']);

  final TeamError error;
  final String detail;

  @override
  String toString() => 'TeamException($error, $detail)';
}
