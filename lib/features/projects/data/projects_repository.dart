import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';

import '../../../core/theme/app_colors.dart';
import '../../subscription/domain/tier.dart';
import '../domain/project.dart';
import '../domain/project_state.dart';

/// Projektek tárolása: a közös `projects` kollekcióban, a tagok listájával
/// (`members`). Mindenki azokat látja, amelyeknek tagja.
class ProjectsRepository {
  ProjectsRepository(UserScopedStore store)
    : _uid = store.uid,
      _col = store.rootCollection<Project>(
        'projects',
        fromFirestore: (id, d) => _from(id, d, me: store.uid),
        toFirestore: _to,
      );

  final String _uid;
  final TypedCollection<Project> _col;

  /// A saját és a velem megosztott projektek, létrehozás szerint.
  Stream<List<Project>> watchAll() => _col
      .watchAll(query: (q) => q.where('members', arrayContains: _uid))
      .map(
        (list) => [...list]
          ..sort((a, b) {
            final x = a.createdAt, y = b.createdAt;
            if (x == null || y == null) return x == null ? 1 : -1;
            return x.compareTo(y);
          }),
      );

  Stream<Project?> watch(String id) => _col.watch(id);

  String create({
    required String name,
    required int colorValue,
    required String iconKey,
    String? teamId,
  }) {
    final id = _col.newId();
    // Offline módban a szerver-visszaigazolás csak később érkezik, ezért
    // nem várunk rá: a helyi cache azonnal frissül.
    unawaited(
      _col.set(
        id,
        Project(
          id: id,
          name: name,
          colorValue: colorValue,
          iconKey: iconKey,
          ownerId: _uid,
          members: [_uid],
          teamId: teamId,
        ),
      ),
    );
    return id;
  }

  Future<void> update(Project p) => _col.update(p.id, {
    'name': p.name,
    'colorValue': p.colorValue,
    'iconKey': p.iconKey,
    'archived': p.archived,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// A munkafolyamat állapotainak mentése (sorrendben, az utolsó a kész).
  Future<void> setStates(String id, List<ProjectState> states) =>
      _col.update(id, {
        'states': [for (final s in states) s.toMap()],
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  Future<void> setArchived(String id, bool archived) => _col.update(id, {
    'archived': archived,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  static Project _from(String id, Map<String, dynamic> d, {String? me}) =>
      Project(
        id: id,
        name: d['name'] as String? ?? '',
        colorValue:
            (d['colorValue'] as num?)?.toInt() ??
            AppColors.projectPalette.first,
        iconKey: d['iconKey'] as String? ?? 'folder',
        archived: d['archived'] as bool? ?? false,
        createdAt: FirestoreConverters.toDateTime(d['createdAt']),
        updatedAt: FirestoreConverters.toDateTime(d['updatedAt']),
        states: ProjectStates.parse(d['states']),
        ownerId: d['ownerId'] as String? ?? '',
        members: FirestoreConverters.toStringList(d['members']),
        memberInfo: {
          for (final e
              in (d['memberInfo'] as Map?)?.entries ??
                  const <MapEntry<Object?, Object?>>[])
            if (e.key is String && e.value is Map)
              e.key as String: ProjectMember(
                uid: e.key as String,
                name: (e.value as Map)['name'] as String? ?? '',
                email: (e.value as Map)['email'] as String? ?? '',
              ),
        },
        ownerTier: Tier.parse(d['ownerTier']),
        ownerTierUntil: FirestoreConverters.toDateTime(d['ownerTierUntil']),
        readOnly: d['readOnly'] as bool? ?? false,
        guestReadOnly:
            me != null &&
            FirestoreConverters.toStringList(d['readOnlyMembers']).contains(me),
        teamId: d['teamId'] as String?,
      );

  static Map<String, dynamic> _to(Project p) => {
    'name': p.name,
    'colorValue': p.colorValue,
    'iconKey': p.iconKey,
    'archived': p.archived,
    'ownerId': p.ownerId,
    'members': p.members,
    if (p.isTeamProject) 'teamId': p.teamId,
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
  };
}
