import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_kit/firebase_kit.dart';

import '../../../core/crypto/note_crypto.dart';
import '../domain/note_lock.dart';
import '../domain/project_note.dart';

/// Jegyzetek tárolása: `users/{uid}/notes` (a `projectId` köti a
/// projekthez). Zárolt jegyzet tartalma az `enc` mezőben, titkosítva.
class NotesRepository {
  NotesRepository(UserScopedStore store)
    : _col = store.collection<ProjectNote>(
        'notes',
        fromFirestore: _from,
        toFirestore: _to,
      );

  final TypedCollection<ProjectNote> _col;

  /// Az előnézet hossza (karakter).
  static const previewLength = 140;

  Stream<List<ProjectNote>> watchAll() => _col.watchAll();

  Stream<List<ProjectNote>> watchByProject(String projectId) => _col
      .watchAll(query: (q) => q.where('projectId', isEqualTo: projectId))
      .map(_sorted);

  Stream<ProjectNote?> watch(String id) => _col.watch(id);

  String create({required String projectId, required String title}) {
    final id = _col.newId();
    unawaited(
      _col.set(id, ProjectNote(id: id, projectId: projectId, title: title)),
    );
    return id;
  }

  Future<void> rename(String id, String title) => _col.update(id, {
    'title': title,
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  Future<void> delete(String id) => _col.delete(id);

  Future<void> deleteByProject(String projectId) =>
      _col.deleteWhere((q) => q.where('projectId', isEqualTo: projectId));

  /// A tartalom mentése: [key] megadásával titkosítva (zárolt jegyzet),
  /// nélküle nyílt szöveggel, előnézettel.
  Future<void> saveContent(
    ProjectNote note, {
    required String content,
    required String plain,
    Uint8List? key,
  }) => _col.update(note.id, {
    ..._contentFields(note, content, plain, key),
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// Zár beállítása, cseréje vagy (null) eltávolítása, a tartalom
  /// titkosításával, illetve visszafejtésével együtt.
  Future<void> setLock(
    ProjectNote note,
    NoteLock? lock, {
    required String content,
    required String plain,
    Uint8List? key,
  }) => _col.update(note.id, {
    'lock': lock?.toMap(),
    ..._contentFields(note, content, plain, lock == null ? null : key),
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// Csak a boríték cseréje (jelszócsere; a tartalom nem változik).
  Future<void> replaceLock(String id, NoteLock lock) => _col.update(id, {
    'lock': lock.toMap(),
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// A zárolt jegyzet tartalma a kulccsal; hibás kulcsnál null.
  static String? open(ProjectNote note, Uint8List key) {
    final sealed = note.sealed;
    if (sealed == null) return note.content;
    final plain = NoteCrypto.open(key, sealed, aad: note.aad);
    return plain == null ? null : utf8.decode(plain);
  }

  static Map<String, Object?> _contentFields(
    ProjectNote note,
    String content,
    String plain,
    Uint8List? key,
  ) {
    if (key == null) {
      return {'content': content, 'preview': _preview(plain), 'enc': null};
    }
    return {
      'content': null,
      'preview': '',
      'enc': NoteCrypto.seal(key, utf8.encode(content), aad: note.aad).toMap(),
    };
  }

  static String _preview(String plain) {
    final s = plain.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s.length <= previewLength ? s : '${s.substring(0, previewLength)}…';
  }

  static List<ProjectNote> _sorted(List<ProjectNote> notes) {
    final copy = [...notes];
    copy.sort((a, b) {
      final ad = a.createdAt, bd = b.createdAt;
      if (ad == null || bd == null) return ad == null ? 1 : -1;
      return ad.compareTo(bd);
    });
    return copy;
  }

  static ProjectNote _from(String id, Map<String, dynamic> d) => ProjectNote(
    id: id,
    projectId: d['projectId'] as String? ?? '',
    title: d['title'] as String? ?? '',
    content: d['content'] as String?,
    preview: d['preview'] as String? ?? '',
    sealed: Sealed.fromMap(d['enc']),
    lock: NoteLock.fromMap(d['lock']),
    createdAt: FirestoreConverters.toDateTime(d['createdAt']),
    updatedAt: FirestoreConverters.toDateTime(d['updatedAt']),
  );

  static Map<String, dynamic> _to(ProjectNote n) => {
    'projectId': n.projectId,
    'title': n.title,
    'content': n.content,
    'preview': n.preview,
    'enc': null,
    'lock': null,
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
  };
}
