import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/sharing_repository.dart';
import '../domain/project_invite.dart';

/// Bejelentkezve a meghívók is olvashatók; kijelentkezve csak a Cloud
/// Function hívások (a meghívó linkjéhez).
final sharingRepositoryProvider = Provider<SharingRepository>((ref) {
  final uid = ref.watch(currentUidProvider);
  return SharingRepository(
    store: uid == null ? null : ref.watch(userStoreProvider),
  );
});

/// A nekem szóló, még megválaszolatlan meghívók.
final myInvitesProvider = StreamProvider<List<ProjectInvite>>((ref) {
  final email = ref.watch(authStateProvider.select((s) => s.value?.email));
  if (email == null || email.isEmpty) return Stream.value(const []);
  return ref.watch(sharingRepositoryProvider).watchMyInvites(email);
});

/// A projekt függő meghívói (csak a tulajdonos látja).
final projectInvitesProvider =
    StreamProvider.family<List<ProjectInvite>, String>(
      (ref, projectId) =>
          ref.watch(sharingRepositoryProvider).watchProjectInvites(projectId),
    );

/// A meghívó linkjének adatai.
final inviteInfoProvider = FutureProvider.autoDispose
    .family<InviteInfo, String>(
      (ref, id) => ref.read(sharingRepositoryProvider).getInvite(id),
    );

/// A meghívó linkjéről indított bejelentkezés / regisztráció után ide
/// térünk vissza.
class PendingInvite extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? id) => state = id;
}

final pendingInviteProvider = NotifierProvider<PendingInvite, String?>(
  PendingInvite.new,
);
