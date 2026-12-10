import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/tier.dart';
import '../../team/application/team_providers.dart';
import '../../team/domain/team.dart';

/// Kinek a kvótájába számít egy feltöltés a projektben, és mennyi hely
/// látszik belőle előre (a szerver mindenképp ellenőrzi).
class AttachmentBilling {
  const AttachmentBilling({
    required this.billTo,
    required this.limits,
    required this.ownUsed,
    required this.teamQuotaFull,
  });

  /// `team:<id>` (csapatprojekt), a projekt tulajdonosa, gyors listán én.
  final String billTo;

  /// A projekt tulajdonosának (csapatnak) csomagkorlátai.
  final TierLimits limits;

  /// Ha a saját kvótámba számít: az eddig használt bájtok; különben null
  /// (a másik fél kvótáját csak a szerver látja).
  final int? ownUsed;

  /// A csapat közös tárhelye megtelt.
  final bool teamQuotaFull;

  static AttachmentBilling of(WidgetRef ref, String projectId) {
    final limits = ref.read(projectOwnerLimitsProvider(projectId));
    final me = ref.read(currentUidProvider) ?? '';
    final project = projectId.isEmpty
        ? null
        : ref.read(projectProvider(projectId));
    final team = project?.isTeamProject ?? false
        ? (ref.read(myTeamsProvider).value ?? const <Team>[])
              .where((t) => t.id == project!.teamId)
              .firstOrNull
        : null;
    final ownerId = project?.ownerId ?? me;
    final billTo = project?.isTeamProject ?? false
        ? 'team:${project!.teamId}'
        : ownerId.isEmpty
        ? me
        : ownerId;
    return AttachmentBilling(
      billTo: billTo,
      limits: limits,
      ownUsed: billTo == me
          ? ref.read(subscriptionProvider).value?.storageBytes ?? 0
          : null,
      teamQuotaFull: team?.quotaFull ?? false,
    );
  }
}
