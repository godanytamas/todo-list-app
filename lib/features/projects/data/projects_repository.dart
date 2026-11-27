import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';

import '../domain/project.dart';

/// Projektek tárolása: `users/{uid}/projects`.
class ProjectsRepository {
  ProjectsRepository(UserScopedStore store)
      : _col = store.collection<Project>(
          'projects',
          fromFirestore: _from,
          toFirestore: _to,
        );

  final TypedCollection<Project> _col;

  Stream<List<Project>> watchAll() => _col.watchAll(
        query: (q) => q.orderBy('createdAt'),
      );

  Stream<Project?> watch(String id) => _col.watch(id);

  String create({
    required String name,
    required int colorValue,
    required String iconKey,
  }) {
    final id = _col.newId();
    // Offline módban a szerver-visszaigazolás csak később érkezik, ezért
    // nem várunk rá: a helyi cache azonnal frissül.
    unawaited(_col.set(
      id,
      Project(id: id, name: name, colorValue: colorValue, iconKey: iconKey),
    ));
    return id;
  }

  Future<void> update(Project p) => _col.update(p.id, {
        'name': p.name,
        'colorValue': p.colorValue,
        'iconKey': p.iconKey,
        'archived': p.archived,
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  Future<void> setArchived(String id, bool archived) => _col.update(id, {
        'archived': archived,
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  static Project _from(String id, Map<String, dynamic> d) => Project(
        id: id,
        name: d['name'] as String? ?? '',
        colorValue: (d['colorValue'] as num?)?.toInt() ?? 0xFF4F6BED,
        iconKey: d['iconKey'] as String? ?? 'folder',
        archived: d['archived'] as bool? ?? false,
        createdAt: FirestoreConverters.toDateTime(d['createdAt']),
      );

  static Map<String, dynamic> _to(Project p) => {
        'name': p.name,
        'colorValue': p.colorValue,
        'iconKey': p.iconKey,
        'archived': p.archived,
        'createdAt': FirestoreConverters.serverTimestamp,
        'updatedAt': FirestoreConverters.serverTimestamp,
      };
}
