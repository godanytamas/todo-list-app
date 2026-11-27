import 'package:firebase_kit/firebase_kit.dart';

import '../domain/tag.dart';

/// Elmentett címkék: `users/{uid}/tags`. A dokumentum azonosítója a címke
/// kisbetűs kulcsa, így ugyanaz a címke csak egyszer szerepel.
class TagsRepository {
  TagsRepository(UserScopedStore store)
      : _col = store.collection<Tag>(
          'tags',
          fromFirestore: (id, d) => Tag(id: id, name: d['name'] as String? ?? id),
          toFirestore: (t) => {
            'name': t.name,
            'createdAt': FirestoreConverters.serverTimestamp,
          },
        );

  final TypedCollection<Tag> _col;

  Stream<List<Tag>> watchAll() => _col
      .watchAll()
      .map((tags) => [...tags]..sort((a, b) => a.name.compareTo(b.name)));

  /// Elmenti a még nem ismert címkéket.
  Future<void> ensure(Iterable<String> names, {Set<String> known = const {}}) async {
    for (final name in names) {
      final key = Tag.keyOf(name);
      if (key.isEmpty || key.contains('/') || known.contains(key)) continue;
      await _col.set(key, Tag(id: key, name: name.trim()));
    }
  }

  Future<void> delete(String id) => _col.delete(id);
}
