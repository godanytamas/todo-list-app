import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/settings/app_preferences.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../data/team_repository.dart';
import '../domain/team.dart';

final teamRepositoryProvider = Provider<TeamRepository>(
  (ref) => TeamRepository(ref.watch(userStoreProvider)),
);

/// Az összes csapatom (egyszerre több csapatnak is tagja lehetek), név
/// szerint.
final myTeamsProvider = StreamProvider<List<Team>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchMyTeams(uid);
});

/// Melyik projektek látszanak az oldalmenüben és a Projektek oldalon:
/// null = a személyes projektjeim (és a velem megosztottak), egyébként egy
/// csapat azonosítója (annak a csapatprojektjei). Eszközönként tárolva.
final projectScopeProvider = NotifierProvider<ProjectScopeNotifier, String?>(
  ProjectScopeNotifier.new,
);

class ProjectScopeNotifier extends Notifier<String?> {
  static const _key = 'projectScope';

  @override
  String? build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_key);
    if (stored == null || stored.isEmpty) return null;
    // Ha már nem vagyok tagja a csapatnak, vissza a személyesre.
    final teams = ref.watch(myTeamsProvider).value;
    if (teams != null && !teams.any((t) => t.id == stored)) return null;
    return stored;
  }

  Future<void> set(String? teamId) async {
    state = teamId;
    final prefs = ref.read(sharedPreferencesProvider);
    if (teamId == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, teamId);
    }
  }
}

/// A kiválasztott nézet csapata (null = személyes nézet).
final scopedTeamProvider = Provider<Team?>((ref) {
  final id = ref.watch(projectScopeProvider);
  if (id == null) return null;
  final teams = ref.watch(myTeamsProvider).value ?? const <Team>[];
  return teams.where((t) => t.id == id).firstOrNull;
});

/// A kiválasztott nézet projektjei: személyes nézetben a nem
/// csapatprojektek, csapat nézetben az adott csapat projektjei.
final scopedProjectsProvider = Provider<AsyncValue<List<Project>>>((ref) {
  final scope = ref.watch(projectScopeProvider);
  return ref
      .watch(projectsProvider)
      .whenData(
        (all) => all
            .where((p) => scope == null ? !p.isTeamProject : p.teamId == scope)
            .toList(),
      );
});

/// A Beállítások → Csapat oldalon megnyitott csapat azonosítója (null =
/// a kiválasztott nézet csapata, ha nincs, az első).
final teamViewSelectionProvider = NotifierProvider<TeamViewSelection, String?>(
  TeamViewSelection.new,
);

class TeamViewSelection extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

/// A Csapat oldalon megnyitott csapat.
final myTeamProvider = Provider<AsyncValue<Team?>>((ref) {
  final teams = ref.watch(myTeamsProvider);
  final chosen =
      ref.watch(teamViewSelectionProvider) ?? ref.watch(projectScopeProvider);
  return teams.whenData((list) {
    if (list.isEmpty) return null;
    return list.where((t) => t.id == chosen).firstOrNull ?? list.first;
  });
});

/// A szerepköröm a Csapat oldalon megnyitott csapatban.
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

/// A Csapat oldalon megnyitott csapat függő meghívói (ezek is foglalnak
/// helyet).
final teamInvitesProvider = StreamProvider<List<TeamInvite>>((ref) {
  final id = ref.watch(myTeamProvider.select((t) => t.value?.id));
  if (id == null || id.isEmpty) return Stream.value(const []);
  return ref.watch(teamRepositoryProvider).watchTeamInvites(id);
});
