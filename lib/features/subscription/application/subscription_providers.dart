import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../data/subscription_repository.dart';
import '../domain/subscription.dart';
import '../domain/tier.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SubscriptionRepository(ref.watch(userStoreProvider)),
);

/// A saját előfizetés (amíg nem töltődött be, free).
final subscriptionProvider = StreamProvider<Subscription>(
  (ref) => ref.watch(subscriptionRepositoryProvider).watch(),
);

/// Fiókszintű csomag (a saját és a legjobb csapaté közül a jobb): a
/// kulcsszinkronhoz és az időexporthoz.
final myTierProvider = Provider<Tier>(
  (ref) =>
      (ref.watch(subscriptionProvider).value ?? Subscription.none).effective,
);

final myLimitsProvider = Provider<TierLimits>(
  (ref) => ref.watch(myTierProvider).limits,
);

/// A saját előfizetésem korlátai: a személyes projektjeimre ez érvényes
/// (a csapattagság nem ad hozzá).
final ownLimitsProvider = Provider<TierLimits>(
  (ref) =>
      (ref.watch(subscriptionProvider).value ?? Subscription.none).ownLimits,
);

/// Egy projekt korlátai (élő szerkesztés, csatolás, privát jegyzet).
/// Csapatprojektnél a csapat csomagja (a szerver tükrözi a projektre),
/// személyes projektnél a tulajdonos saját csomagja. A gyors lista (üres
/// azonosító) a sajátom.
final projectOwnerLimitsProvider = Provider.family<TierLimits, String>((
  ref,
  projectId,
) {
  if (projectId.isEmpty) return ref.watch(ownLimitsProvider);
  final project = ref.watch(projectProvider(projectId));
  if (project == null) return ref.watch(ownLimitsProvider);
  if (project.isTeamProject) return project.ownerTierNow.limits;
  final me = ref.watch(currentUidProvider);
  // A saját projektnél a saját (frissebb) előfizetésem dönt.
  if (project.ownerId.isEmpty || project.ownerId == me) {
    return ref.watch(ownLimitsProvider);
  }
  return project.ownerTierNow.limits;
});

/// A saját személyes projektjeim száma (a free korláthoz; a
/// csapatprojektek nem számítanak bele).
final ownedProjectCountProvider = Provider<int>((ref) {
  final me = ref.watch(currentUidProvider);
  final projects = ref.watch(projectsProvider).value ?? const <Project>[];
  return projects.where((p) => p.isOwner(me) && !p.isTeamProject).length;
});
