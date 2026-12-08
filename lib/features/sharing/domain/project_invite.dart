/// Egy projekt meghívó (`invites/{id}`; a Cloud Functions írja).
class ProjectInvite {
  const ProjectInvite({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.email,
    this.invitedByName = '',
    this.status = InviteStatus.pending,
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String projectName;

  /// A meghívott e-mail címe (kisbetűsen).
  final String email;
  final String invitedByName;
  final InviteStatus status;
  final DateTime? createdAt;
}

enum InviteStatus {
  pending,
  accepted,
  declined,
  revoked;

  static InviteStatus parse(Object? v) => InviteStatus.values.firstWhere(
    (s) => s.name == v,
    orElse: () => InviteStatus.revoked,
  );
}

/// A meghívó linkjéhez tartozó adatok (bejelentkezés nélkül is lekérhető).
class InviteInfo {
  const InviteInfo({required this.invite, required this.registered});

  final ProjectInvite invite;

  /// Van-e már fiók a meghívott e-mail címmel.
  final bool registered;
}

/// A megosztás műveleteinek hibái.
enum SharingError {
  alreadyMember,
  invalidEmail,
  wrongEmail,
  notPending,
  notFound,

  /// A meghíváshoz Pro csomag kell.
  proRequired,

  /// Elérte a vendégek számának korlátját.
  guestLimit,
  other,
}

class SharingException implements Exception {
  const SharingException(this.error, [this.detail = '']);

  final SharingError error;
  final String detail;

  @override
  String toString() => detail.isEmpty ? error.name : detail;
}
