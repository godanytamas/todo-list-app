import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';

import '../../../core/crypto/note_crypto.dart';
import '../domain/note_lock.dart';
import '../domain/project_note.dart';

/// Jegyzetek tárolása: a közös `notes` kollekcióban (a `projectId` köti a
/// projekthez, az `access` a projekt tagjainak másolata). Zárolt jegyzet
/// tartalma az `enc` mezőben, titkosítva.
class NotesRepository {
  NotesRepository(UserScopedStore store, {this._members, this._sync})
    : _uid = store.uid,
      _db = store.firestore {
    _col = store.rootCollection<ProjectNote>(
      'notes',
      fromFirestore: _from,
      toFirestore: _to,
    );
  }

  final String _uid;
  final FirebaseFirestore _db;
  final List<String>? Function(String projectId)? _members;

  /// A közös írások bélyegzése az ütközésfelismeréshez (null: tesztben).
  final SyncWriter? _sync;

  /// Az ütközésfelismerés kollekciója és mezőcsoportjai: a cím és a nyílt
  /// tartalom. A zárolt jegyzetet szerkesztési zár védi, azt nem követjük.
  static const syncCollection = 'notes';
  static const syncTitle = 'title';
  static const syncContent = 'content';

  /// A jegyzet követett csoportjai (összehasonlítható értékek).
  static Map<String, Object?> syncGroups(ProjectNote n) => {
    syncTitle: n.title,
    if (!n.isLocked) syncContent: n.content,
  };

  /// Nyers dokumentumadatból jegyzet (az ütközésfelismeréshez).
  static ProjectNote fromData(String id, Map<String, dynamic> data) =>
      _from(id, data);

  Map<String, Object?> _stamp(
    String id,
    String group, {
    required Object? base,
    required Object? next,
    bool merge = false,
  }) =>
      _sync?.stamp(
        syncCollection,
        id,
        base: {group: base},
        next: {group: next},
        groups: [group],
        merge: merge,
      ) ??
      const {};
  late final TypedCollection<ProjectNote> _col;

  late final QueryBuilder _mine = whereContains('access', _uid);

  /// Az előnézet hossza (karakter).
  static const previewLength = 140;

  Stream<List<ProjectNote>> watchAll() => _col.watchAll(query: _mine);

  Stream<List<ProjectNote>> watchByProject(String projectId) => _col
      .watchAll(query: (q) => _mine(q).where('projectId', isEqualTo: projectId))
      .map(_sorted);

  Stream<ProjectNote?> watch(String id) => _col.watch(id);

  /// A jegyzet friss állapota közvetlenül a szerverről (a helyi
  /// gyorsítótár kihagyásával; hiba esetén a gyorsítótárból).
  Future<ProjectNote?> fetch(String id) async {
    final ref = _db.collection('notes').doc(id);
    DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await ref.get(const GetOptions(source: Source.server));
    } catch (_) {
      snap = await ref.get();
    }
    final d = snap.data();
    return d == null ? null : _from(id, d);
  }

  String create({required String projectId, required String title}) {
    final id = _col.newId();
    unawaited(
      _col.set(id, ProjectNote(id: id, projectId: projectId, title: title)),
    );
    return id;
  }

  /// Átnevezés; a [previous] (a korábbi cím) az ütközésfelismeréshez kell.
  Future<void> rename(String id, String title, {String? previous}) =>
      _col.update(id, {
        'title': title,
        if (previous != null)
          ..._stamp(id, syncTitle, base: previous, next: title),
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  Future<void> delete(String id) => _col.delete(id);

  /// Archiválás, illetve ([archived] = false) visszaállítás.
  Future<void> setArchived(String id, bool archived) => _col.update(id, {
    'archived': archived,
    'archivedAt': archived ? FirestoreConverters.serverTimestamp : null,
  });

  /// Privát (csak a szerzője látja) vagy újra a projekt tagjaival közös.
  /// Csak a szerző kapcsolhatja; a szabályok Team csomagot kérnek hozzá.
  Future<void> setPrivate(ProjectNote note, bool private) =>
      _col.update(note.id, {
        'private': private,
        'access': private ? [_uid] : _members?.call(note.projectId) ?? [_uid],
        'updatedAt': FirestoreConverters.serverTimestamp,
      });

  Future<void> deleteByProject(String projectId) => _col.deleteWhere(
    (q) => _mine(q).where('projectId', isEqualTo: projectId),
  );

  /// A tartalom mentése: [key] megadásával titkosítva (zárolt jegyzet),
  /// nélküle nyílt szöveggel, előnézettel. A közös szerkesztés új
  /// korszakot kezd (lásd [ProjectNote.liveEpoch]).
  Future<void> saveContent(
    ProjectNote note, {
    required String content,
    required String plain,
    Uint8List? key,
  }) => _col.update(note.id, {
    ..._contentFields(note, content, plain, key),
    if (key == null && !note.isLocked)
      ..._stamp(note.id, syncContent, base: note.content, next: content)
    else
      '${FieldSync.field}.$syncContent': FieldValue.delete(),
    'liveEpoch': _col.newId(),
    'updatedAt': FirestoreConverters.serverTimestamp,
  });

  /// Egy korábbi (nyílt) tartalom visszaállítása ütközés után.
  Future<void> restoreContent(ProjectNote current, String? content) =>
      saveContent(
        current,
        content: content ?? '',
        plain: notePlainText(content),
      );

  /// A közös szerkesztés eredményének mentése, csak ha a [rev] újabb a
  /// már elmentettnél (így egy lemaradt kliens nem írhat vissza régebbi
  /// állapotot), és a jegyzet közben nem lett zárolva.
  Future<void> saveLive(
    String noteId, {
    required int rev,
    required String epoch,
    required String content,
    required String plain,
  }) async {
    final ref = _db.collection('notes').doc(noteId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final d = snap.data();
      if (d == null || d['lock'] != null) return;
      if ((d['liveEpoch'] as String? ?? '') != epoch) return;
      final saved = (d['liveRev'] as num?)?.toInt() ?? 0;
      if (saved >= rev) return;
      tx.update(ref, {
        'content': content,
        'preview': _preview(plain),
        'enc': null,
        'liveRev': rev,
        // Az élő szerkesztés összefésül: a mentés mindenki addigi
        // változását tartalmazza, így nem írja felül őket.
        ..._stamp(noteId, syncContent, base: null, next: content, merge: true),
        'updatedAt': FirestoreConverters.serverTimestamp,
      });
    });
  }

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
    '${FieldSync.field}.$syncContent': FieldValue.delete(),
    'liveEpoch': _col.newId(),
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
    liveRev: (d['liveRev'] as num?)?.toInt() ?? 0,
    liveEpoch: d['liveEpoch'] as String? ?? '',
    archived: d['archived'] == true,
    archivedAt: FirestoreConverters.toDateTime(d['archivedAt']),
    createdBy: d['createdBy'] as String? ?? '',
    isPrivate: d['private'] == true,
  );

  Map<String, dynamic> _to(ProjectNote n) => {
    'projectId': n.projectId,
    'access': _members?.call(n.projectId) ?? [_uid],
    'createdBy': _uid,
    'title': n.title,
    'content': n.content,
    'preview': n.preview,
    'enc': null,
    'lock': null,
    'archived': false,
    'createdAt': FirestoreConverters.serverTimestamp,
    'updatedAt': FirestoreConverters.serverTimestamp,
  };
}
