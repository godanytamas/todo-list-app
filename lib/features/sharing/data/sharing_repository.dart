import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_kit/firebase_kit.dart';

import '../domain/project_invite.dart';

/// Projektek megosztása: a meghívók olvasása (`invites`) és a tagságot
/// módosító Cloud Function hívások.
class SharingRepository {
  SharingRepository({UserScopedStore? store, FirebaseFunctions? functions})
    : _invites = store?.rootCollection<ProjectInvite>(
        'invites',
        fromFirestore: inviteFrom,
        toFirestore: (_) => throw UnsupportedError('read-only'),
      ),
      _uid = store?.uid,
      _fnOverride = functions;

  final TypedCollection<ProjectInvite>? _invites;
  final String? _uid;
  final FirebaseFunctions? _fnOverride;

  FirebaseFunctions get _fn =>
      _fnOverride ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  /// A projekt függő meghívói (a tulajdonosnak).
  Stream<List<ProjectInvite>> watchProjectInvites(String projectId) =>
      _invites!.watchAll(
        query: (q) => q
            .where('ownerId', isEqualTo: _uid)
            .where('projectId', isEqualTo: projectId)
            .where('status', isEqualTo: 'pending'),
      );

  /// A nekem szóló függő meghívók.
  Stream<List<ProjectInvite>> watchMyInvites(String email) =>
      _invites!.watchAll(
        query: (q) => q
            .where('email', isEqualTo: email.trim().toLowerCase())
            .where('status', isEqualTo: 'pending'),
      );

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      return (await _fn.httpsCallable(name).call<Object?>(data)).data;
    } on FirebaseFunctionsException catch (e) {
      throw SharingException(switch (e.code) {
        'already-exists' => SharingError.alreadyMember,
        'invalid-argument' when e.message == 'email' =>
          SharingError.invalidEmail,
        'permission-denied' when e.message == 'wrong-email' =>
          SharingError.wrongEmail,
        'failed-precondition' => SharingError.notPending,
        'not-found' => SharingError.notFound,
        'resource-exhausted' when e.message == 'guest-limit' =>
          SharingError.guestLimit,
        'resource-exhausted' => SharingError.proRequired,
        _ => SharingError.other,
      }, e.message ?? e.code);
    } catch (e) {
      throw SharingException(SharingError.other, '$e');
    }
  }

  /// Meghívás e-mail címmel. Igazat ad, ha az e-mail is kiment.
  Future<bool> invite(String projectId, String email) async {
    final data = await _call('inviteToProject', {
      'projectId': projectId,
      'email': email.trim(),
    });
    return data is Map && data['mailed'] == true;
  }

  Future<InviteInfo> getInvite(String inviteId) async {
    final data = await _call('getInvite', {'inviteId': inviteId});
    final d = data is Map ? data : const {};
    return InviteInfo(
      invite: ProjectInvite(
        id: inviteId,
        projectId: '${d['projectId'] ?? ''}',
        projectName: '${d['projectName'] ?? ''}',
        email: '${d['email'] ?? ''}',
        invitedByName: '${d['invitedByName'] ?? ''}',
        status: InviteStatus.parse(d['status']),
      ),
      registered: d['registered'] == true,
    );
  }

  /// Elfogadás vagy elutasítás; elfogadáskor a projekt azonosítóját adja.
  Future<String?> respond(String inviteId, {required bool accept}) async {
    final data = await _call('respondToInvite', {
      'inviteId': inviteId,
      'accept': accept,
    });
    final id = data is Map ? data['projectId'] : null;
    return id is String && id.isNotEmpty ? id : null;
  }

  Future<void> leave(String projectId) =>
      _call('leaveProject', {'projectId': projectId});

  Future<void> removeMember(String projectId, String uid) =>
      _call('removeMember', {'projectId': projectId, 'uid': uid});

  Future<void> revoke(String inviteId) =>
      _call('revokeInvite', {'inviteId': inviteId});

  static ProjectInvite inviteFrom(String id, Map<String, dynamic> d) =>
      ProjectInvite(
        id: id,
        projectId: d['projectId'] as String? ?? '',
        projectName: d['projectName'] as String? ?? '',
        email: d['email'] as String? ?? '',
        invitedByName: d['invitedByName'] as String? ?? '',
        status: InviteStatus.parse(d['status']),
        createdAt: FirestoreConverters.toDateTime(d['createdAt']),
      );
}
