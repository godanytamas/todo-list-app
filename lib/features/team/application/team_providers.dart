import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../subscription/application/subscription_providers.dart';
import '../data/team_repository.dart';
import '../domain/team.dart';

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(ref.watch(userStoreProvider)),
);

/// A csapatom azonosítója (az előfizetésemre tükrözve).
final myTeamIdProvider = Provider<String?>(
  (ref) => ref.watch(subscriptionProvider.select((s) => s.value?.teamId)),
);

/// A csapatom (null, ha nem vagyok csapattag).
final myTeamProvider = StreamProvider<Team?>((ref) {
  final id = ref.watch(myTeamIdProvider);
  if (id == null || id.isEmpty) return Stream.value(null);
  return ref.watch(teamRepositoryProvider).watchTeam(id);
});

/// A szerepköröm a csapatban.
final myTeamRoleProvider = Provider<TeamRole?>((ref) {
  final team = ref.watch(myTeamProvider).value;
  if (team == null) return null;
  return team.roleOf(ref.watch(currentUidProvider));
});

/// A nekem szóló csapatmeghívók.
final myTeamInvitesProvider = StreamProvider<List<TeamInvite>>((ref) {
  final email = ref.watch(authStateProvider.select((s) => s.value?.email));
  if (email == null || email.isEmpty) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchMyInvites(email);
});

/// A csapatom függő meghívói.
final teamInvitesProvider = StreamProvider<List<TeamInvite>>((ref) {
  final id = ref.watch(myTeamIdProvider);
  if (id == null || id.isEmpty) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchTeamInvites(id);
});
