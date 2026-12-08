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

/// A most érvényes saját csomag.
final myTierProvider = Provider<Tier>(
  (ref) => (ref.watch(subscriptionProvider).value ?? Subscription.none)
      .effective,
);

final myLimitsProvider = Provider<TierLimits>(
  (ref) => ref.watch(myTierProvider).limits,
);

/// Egy projekt tulajdonosának korlátai (élő szerkesztés, csatolás). A
/// gyors lista (üres azonosító) a sajátom.
final projectOwnerLimitsProvider = Provider.family<TierLimits, String>((
  ref,
  projectId,
) {
  if (projectId.isEmpty) return ref.watch(myLimitsProvider);
  final project = ref.watch(projectProvider(projectId));
  if (project == null) return ref.watch(myLimitsProvider);
  final me = ref.watch(currentUidProvider);
  // A saját projektnél a saját (frissebb) előfizetésem dönt.
  if (project.ownerId.isEmpty || project.ownerId == me) {
    return ref.watch(myLimitsProvider);
  }
  return project.ownerTierNow.limits;
});

/// A saját projektjeim száma (a free korláthoz).
final ownedProjectCountProvider = Provider<int>((ref) {
  final me = ref.watch(currentUidProvider);
  final projects = ref.watch(projectsProvider).value ?? const <Project>[];
  return projects.where((p) => p.isOwner(me)).length;
});
