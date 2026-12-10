import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../subscription/application/subscription_providers.dart';
import '../data/releases_repository.dart';
import '../domain/release.dart';

final releasesRepositoryProvider = Provider<ReleasesRepository>(
  (ref) => ReleasesRepository(
    ref.watch(userStoreProvider),
    members: (projectId) => ref.read(projectProvider(projectId))?.members,
  ),
);

/// Egy projekt release-ei céldátum szerint.
final projectReleasesProvider = StreamProvider.family<List<Release>, String>(
  (ref, projectId) =>
      ref.watch(releasesRepositoryProvider).watchByProject(projectId),
);

/// Az összes látható release (összesített roadmap).
final allReleasesProvider = StreamProvider<List<Release>>(
  (ref) => ref.watch(releasesRepositoryProvider).watchAll(),
);

final releaseByIdProvider = StreamProvider.family<Release?, String>(
  (ref, id) => ref.watch(releasesRepositoryProvider).watchOne(id),
);

/// Használhatók-e a projektben a release-ek (a projekt tulajdonosának,
/// csapatprojektnél a csapatnak a csomagja szerint). A szerver is ezt
/// ellenőrzi.
final releasesEnabledProvider = Provider.family<bool, String>(
  (ref, projectId) =>
      projectId.isNotEmpty &&
      ref.watch(projectOwnerLimitsProvider(projectId)).releases,
);

/// A projektek, amelyekben használhatók a release-ek (nem archiváltak).
final releaseProjectsProvider = Provider<List<Project>>((ref) {
  final projects = ref.watch(projectsProvider).value ?? const <Project>[];
  return [
    for (final p in projects)
      if (!p.archived && ref.watch(releasesEnabledProvider(p.id))) p,
  ];
});

/// A release-ek neve azonosító szerint (pl. az ütközési lapon).
final releaseNamesProvider = Provider<Map<String, String>>((ref) {
  final all = ref.watch(allReleasesProvider).value ?? const <Release>[];
  return {for (final r in all) r.id: r.name};
});

/// A release nézetben összecsukott release-ek (munkamenetre).
final collapsedReleasesProvider =
    NotifierProvider<CollapsedReleases, Set<String>>(CollapsedReleases.new);

class CollapsedReleases extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}
