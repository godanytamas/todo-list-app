import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_kit/firebase_kit.dart';

import '../../subscription/domain/tier.dart';
import '../domain/team.dart';

/// A csapat olvasása (`teams`, `teamInvites`) és a csapatot módosító Cloud
/// Function hívások. Írni csak a szerver ír.
class TeamRepository {
  TeamRepository(UserScopedStore store, {FirebaseFunctions? functions})
    : _teams = store.rootCollection<Team>(
        'teams',
        fromFirestore: teamFrom,
        toFirestore: (_) => throw UnsupportedError('read-only'),
      ),
      _invites = store.rootCollection<TeamInvite>(
        'teamInvites',
        fromFirestore: inviteFrom,
        toFirestore: (_) => throw UnsupportedError('read-only'),
      ),
      _fnOverride = functions;

  final TypedCollection<Team> _teams;
  final TypedCollection<TeamInvite> _invites;
  final FirebaseFunctions? _fnOverride;

  FirebaseFunctions get _fn =>
      _fnOverride ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  Stream<Team?> watchTeam(String id) => _teams.watch(id);

  /// Az összes csapatom, név szerint.
  Stream<List<Team>> watchMyTeams(String uid) => _teams
      .watchAll(query: (q) => q.where('members', arrayContains: uid))
      .map(
        (list) => [
          ...list,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      );

  /// A nekem szóló függő csapatmeghívók.
  Stream<List<TeamInvite>> watchMyInvites(String email) => _invites.watchAll(
    query: (q) => q
        .where('email', isEqualTo: email.trim().toLowerCase())
        .where('status', isEqualTo: 'pending'),
  );

  /// A csapat függő meghívói (a tagoknak).
  Stream<List<TeamInvite>> watchTeamInvites(String teamId) => _invites.watchAll(
    query: (q) => q
        .where('teamId', isEqualTo: teamId)
        .where('status', isEqualTo: 'pending'),
  );

  Future<Object?> _call(String name, [Map<String, Object?>? data]) async {
    try {
      return (await _fn.httpsCallable(name).call<Object?>(data)).data;
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'internal' && e.message == 'paddle') {
        final d = e.details;
        final code = d is Map ? (d['code'] ?? d['status']) : null;
        throw TeamException(TeamError.paddle, '${code ?? ''}');
      }
      throw TeamException(switch ((e.code, e.message)) {
        ('already-exists', 'already-in-team') => TeamError.alreadyInTeam,
        ('resource-exhausted', 'seats-full') => TeamError.seatsFull,
        ('failed-precondition', 'seats-in-use') => TeamError.seatsInUse,
        ('failed-precondition', 'owner-must-transfer') =>
          TeamError.ownerMustTransfer,
        ('already-exists', _) => TeamError.alreadyMember,
        ('invalid-argument', 'email') => TeamError.invalidEmail,
        ('permission-denied', 'wrong-email') => TeamError.wrongEmail,
        ('permission-denied', _) => TeamError.permission,
        ('failed-precondition', 'active-subscription') =>
          TeamError.activeSubscription,
        ('failed-precondition', _) => TeamError.notPending,
        _ => TeamError.other,
      }, e.message ?? e.code);
    } catch (e) {
      throw TeamException(TeamError.other, '$e');
    }
  }

  Future<String> create(String name) async {
    final data = await _call('createTeam', {'name': name.trim()});
    return '${(data is Map ? data['teamId'] : null) ?? ''}';
  }

  /// Meghívás e-mail címmel. Igazat ad, ha az e-mail is kiment. Csak
  /// annyi tag és függő meghívó lehet, ahány hely ki van fizetve
  /// ([TeamError.seatsFull]).
  Future<bool> invite(String teamId, String email) async {
    final data = await _call('inviteToTeam', {
      'teamId': teamId,
      'email': email.trim(),
    });
    return data is Map && data['mailed'] == true;
  }

  Future<void> revokeInvite(String inviteId) =>
      _call('revokeTeamInvite', {'inviteId': inviteId});

  Future<void> respond(String inviteId, {required bool accept}) =>
      _call('respondToTeamInvite', {'inviteId': inviteId, 'accept': accept});

  /// Tag eltávolítása; a csapatprojektjeit [takeoverBy] veszi át (alapból
  /// a műveletet végző).
  Future<void> removeMember(String teamId, String uid, {String? takeoverBy}) =>
      _call('removeTeamMember', {
        'teamId': teamId,
        'uid': uid,
        'takeoverBy': ?takeoverBy,
      });

  /// Kilépés a csapatból (a tulajdonos előbb átadja a csapatot).
  Future<void> leave(String teamId) =>
      _call('removeTeamMember', {'teamId': teamId});

  Future<void> setRole(String teamId, String uid, TeamRole role) =>
      _call('setTeamRole', {'teamId': teamId, 'uid': uid, 'role': role.name});

  /// A tulajdonjog átadása egy tagnak (én admin leszek).
  Future<void> transferOwnership(String teamId, String uid) =>
      _call('transferTeamOwnership', {'teamId': teamId, 'uid': uid});

  /// A fizetett helyek száma (csak a tulajdonos; élő előfizetésnél
  /// arányosan számláz a Paddle).
  Future<void> setSeats(String teamId, int seats) =>
      _call('setTeamSeats', {'teamId': teamId, 'seats': seats});

  Future<void> rename(String teamId, String name) =>
      _call('renameTeam', {'teamId': teamId, 'name': name});

  Future<void> delete(String teamId) => _call('deleteTeam', {'teamId': teamId});

  static Team teamFrom(String id, Map<String, dynamic> d) {
    final roles = (d['roles'] as Map?) ?? const {};
    final info = (d['memberInfo'] as Map?) ?? const {};
    final ownerId = d['ownerId'] as String? ?? '';
    final members =
        [
          for (final uid in FirestoreConverters.toStringList(d['members']))
            TeamMember(
              uid: uid,
              name: '${(info[uid] as Map?)?['name'] ?? ''}',
              email: '${(info[uid] as Map?)?['email'] ?? ''}',
              role: uid == ownerId
                  ? TeamRole.owner
                  : TeamRole.parse(roles[uid]),
            ),
        ]..sort((a, b) {
          final r = a.role.index.compareTo(b.role.index);
          return r != 0
              ? r
              : a.label.toLowerCase().compareTo(b.label.toLowerCase());
        });
    return Team(
      id: id,
      name: d['name'] as String? ?? '',
      ownerId: ownerId,
      members: members,
      seats: (d['seats'] as num?)?.toInt() ?? teamMinSeats,
      tier: Tier.parse(d['tier']),
      tierUntil: FirestoreConverters.toDateTime(d['tierUntil']),
      storageBytes: (d['storageBytes'] as num?)?.toInt() ?? 0,
      quotaFull: d['quotaFull'] as bool? ?? false,
      paddleStatus: d['paddleStatus'] as String?,
      cancelAtPeriodEnd: d['cancelAtPeriodEnd'] as bool? ?? false,
      currentPeriodEnd: FirestoreConverters.toDateTime(d['currentPeriodEnd']),
      hasPaddleCustomer:
          (d['paddleCustomerId'] as String?)?.isNotEmpty ?? false,
    );
  }

  static TeamInvite inviteFrom(String id, Map<String, dynamic> d) => TeamInvite(
    id: id,
    teamId: d['teamId'] as String? ?? '',
    teamName: d['teamName'] as String? ?? '',
    email: d['email'] as String? ?? '',
    invitedByName: d['invitedByName'] as String? ?? '',
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
  );
}
