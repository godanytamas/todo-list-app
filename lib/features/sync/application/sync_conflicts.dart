import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/settings/app_preferences.dart';
import '../../notes/application/notes_providers.dart';
import '../../notes/data/notes_repository.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/data/task_sync.dart';
import '../../tasks/data/tasks_repository.dart';
import '../data/sync_journal_store.dart';
import '../domain/sync_journal.dart';

/// Ennek az eszköznek (telepítésnek) az azonosítója: a szinkron bélyegek
/// ebből tudják, melyik írás a sajátunk.
final syncDeviceIdProvider = Provider<String>((ref) {
  const key = 'syncDeviceId';
  final prefs = ref.watch(sharedPreferencesProvider);
  final stored = prefs.getString(key);
  if (stored != null && stored.isNotEmpty) return stored;
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final rnd = Random.secure();
  final id = [for (var i = 0; i < 16; i++) chars[rnd.nextInt(chars.length)]]
      .join();
  unawaited(prefs.setString(key, id));
  return id;
});

/// A repository-k ezzel bélyegzik a közös dokumentumok írásait; minden
/// saját írás a naplóba kerül.
final syncWriterProvider = Provider<SyncWriter>((ref) {
  final uid = ref.watch(currentUidProvider) ?? '';
  return SyncWriter(
    writer: ref.watch(syncDeviceIdProvider),
    uid: uid,
    onWrite: (collection, docId, values) => ref
        .read(syncConflictsProvider.notifier)
        .record(collection, docId, values),
  );
});

/// Egy követett kollekció ismerete: a dokumentumból a csoportok értékei,
/// a cím, a projekt, és egy saját változat visszaállítása.
abstract interface class SyncAdapter {
  Map<String, Object?> groups(String id, Map<String, dynamic> data);
  String title(Map<String, dynamic> data);
  String projectId(Map<String, dynamic> data);
  Future<void> restore(Ref ref, SyncConflict conflict);
}

class _TaskAdapter implements SyncAdapter {
  const _TaskAdapter();

  @override
  Map<String, Object?> groups(String id, Map<String, dynamic> data) =>
      TaskSync.groups(TasksRepository.fromData(id, data));

  @override
  String title(Map<String, dynamic> data) => data['title'] as String? ?? '';

  @override
  String projectId(Map<String, dynamic> data) =>
      data['projectId'] as String? ?? '';

  @override
  Future<void> restore(Ref ref, SyncConflict c) async {
    final repo = ref.read(tasksRepositoryProvider);
    final current = await repo.get(c.docId);
    if (current == null) return;
    final mine = TaskSync.apply(current, c.group, FieldSync.decode(c.mine));
    await repo.save(mine, previous: current);
  }
}

class _NoteAdapter implements SyncAdapter {
  const _NoteAdapter();

  @override
  Map<String, Object?> groups(String id, Map<String, dynamic> data) =>
      NotesRepository.syncGroups(NotesRepository.fromData(id, data));

  @override
  String title(Map<String, dynamic> data) => data['title'] as String? ?? '';

  @override
  String projectId(Map<String, dynamic> data) =>
      data['projectId'] as String? ?? '';

  @override
  Future<void> restore(Ref ref, SyncConflict c) async {
    final repo = ref.read(notesRepositoryProvider);
    final current = await repo.fetch(c.docId);
    if (current == null) return;
    final mine = FieldSync.decode(c.mine);
    if (c.group == NotesRepository.syncTitle) {
      await repo.rename(
        c.docId,
        mine as String? ?? '',
        previous: current.title,
      );
    } else if (c.group == NotesRepository.syncContent && !current.isLocked) {
      await repo.restoreContent(current, mine as String?);
    }
  }
}

const _adapters = <String, SyncAdapter>{
  TaskSync.collection: _TaskAdapter(),
  NotesRepository.syncCollection: _NoteAdapter(),
};

/// A felismert, még el nem döntött ütközések.
final syncConflictsProvider =
    NotifierProvider<SyncConflictsNotifier, List<SyncConflict>>(
      SyncConflictsNotifier.new,
    );

/// Ütközésfelismerés a saját írások naplója alapján.
///
/// Minden saját írás (csoportonként) a naplóba kerül. Amíg egy bejegyzés
/// él, figyeljük a dokumentumot: ha más úgy írta felül a csoportot, hogy
/// az írása nem a mi értékünkből indult (pl. offline szerkesztett, és a
/// kapcsolat visszatértekor a változása a miénk után ért fel), az
/// ütközés. A felhasználó eldöntheti, visszaállítja-e a saját változatát.
class SyncConflictsNotifier extends Notifier<List<SyncConflict>> {
  /// Ennyi ideig figyelünk egy saját írást.
  static const ttl = Duration(days: 14);
  static const maxEntries = 300;

  final _entries = <String, SyncJournalEntry>{};
  final _subs = <String, StreamSubscription<Object?>>{};
  SyncJournalStore? _store;
  Timer? _saveTimer;

  @override
  List<SyncConflict> build() {
    ref.onDispose(_dispose);
    final uid = ref.watch(currentUidProvider);
    _entries.clear();
    if (uid == null) {
      _store = null;
      return const [];
    }
    final store = _store = SyncJournalStore(
      ref.watch(sharedPreferencesProvider),
      uid,
    );
    final limit = DateTime.now().subtract(ttl);
    for (final e in store.loadEntries()) {
      if (e.at.isAfter(limit)) _entries[e.key] = e;
    }
    scheduleMicrotask(_subscribeAll);
    return store.loadConflicts();
  }

  void _dispose() {
    if (_saveTimer != null) {
      _saveTimer?.cancel();
      _saveTimer = null;
      try {
        _persistNow();
      } catch (_) {
        // Megszűnt állapot: a következő indításkor a napló újraépül.
      }
    }
    for (final s in _subs.values) {
      unawaited(s.cancel());
    }
    _subs.clear();
  }

  /// Saját írás naplózása (a `SyncWriter` hívja).
  void record(String collection, String docId, Map<String, Object?> values) {
    if (_store == null || !_adapters.containsKey(collection)) return;
    final now = DateTime.now();
    for (final e in values.entries) {
      final entry = SyncJournalEntry(
        collection: collection,
        docId: docId,
        group: e.key,
        value: FieldSync.encode(e.value),
        at: now,
      );
      _entries[entry.key] = entry;
    }
    _trim();
    // Az írás akár build közben is indulhat: a figyelés később indul.
    scheduleMicrotask(() => _watch(collection, docId));
    _schedulePersist();
  }

  /// Döntés egy ütközésről: [keepMine] esetén a saját változat visszaáll,
  /// egyébként a jelenlegi marad.
  Future<void> resolve(SyncConflict conflict, {required bool keepMine}) async {
    state = [
      for (final c in state)
        if (c.key != conflict.key) c,
    ];
    _schedulePersist();
    if (keepMine) {
      await _adapters[conflict.collection]?.restore(ref, conflict);
    }
  }

  void _trim() {
    if (_entries.length <= maxEntries) return;
    final sorted = _entries.values.toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    for (final e in sorted.take(_entries.length - maxEntries)) {
      _entries.remove(e.key);
    }
  }

  void _subscribeAll() {
    if (_store == null) return;
    for (final e in [..._entries.values]) {
      _watch(e.collection, e.docId);
    }
  }

  void _watch(String collection, String docId) {
    final key = '$collection/$docId';
    if (_store == null || _subs.containsKey(key)) return;
    final db = ref.read(userStoreProvider).firestore;
    _subs[key] = db
        .collection(collection)
        .doc(docId)
        .snapshots()
        .listen(
          (snap) => _onSnapshot(collection, docId, snap),
          // Pl. elvesztettük a hozzáférést: nincs mit figyelni.
          onError: (Object _) => _forget(collection, docId),
        );
  }

  void _forget(String collection, String docId) {
    final key = '$collection/$docId';
    _entries.removeWhere((_, e) => e.docKey == key);
    unawaited(_subs.remove(key)?.cancel());
    _schedulePersist();
  }

  void _onSnapshot(
    String collection,
    String docId,
    DocumentSnapshot<Map<String, dynamic>> snap,
  ) {
    final adapter = _adapters[collection];
    final docKey = '$collection/$docId';
    final mine = [
      for (final e in _entries.values)
        if (e.docKey == docKey) e,
    ];
    if (adapter == null || mine.isEmpty) {
      unawaited(_subs.remove(docKey)?.cancel());
      return;
    }
    final data = snap.data();
    final exists = snap.exists && data != null;
    final stamps = exists
        ? FieldStamp.allOf(data)
        : const <String, FieldStamp>{};
    final writer = ref.read(syncDeviceIdProvider);
    var changed = false;
    // Megjegyezzük, ha az írásunk már látszik (a helyi, még fel nem küldött
    // változat is számít).
    for (final e in mine) {
      if (!e.seen && e.isOwn(stamps[e.group], writer)) {
        _entries[e.key] = e.markSeen();
        changed = true;
      }
    }
    // A még fel nem küldött saját írás eltakarja a szerver állapotát.
    if (snap.metadata.hasPendingWrites) {
      if (changed) _schedulePersist();
      return;
    }
    final groups = exists ? adapter.groups(docId, data) : const {};
    final found = <SyncConflict>[];
    for (final e in [for (final m in mine) _entries[m.key] ?? m]) {
      final verdict = evaluateEntry(
        e,
        exists: exists,
        current: groups[e.group],
        stamp: stamps[e.group],
        writer: writer,
      );
      if (verdict == SyncVerdict.pending) continue;
      _entries.remove(e.key);
      changed = true;
      if (verdict == SyncVerdict.conflict) {
        found.add(
          SyncConflict(
            collection: collection,
            docId: docId,
            group: e.group,
            title: adapter.title(data!),
            projectId: adapter.projectId(data),
            mine: e.value,
            theirs: FieldSync.encode(groups[e.group]),
            byUid: stamps[e.group]?.uid ?? '',
            at: DateTime.now(),
          ),
        );
      }
    }
    if (!_entries.values.any((e) => e.docKey == docKey)) {
      unawaited(_subs.remove(docKey)?.cancel());
    }
    if (found.isNotEmpty) {
      final keys = {for (final c in found) c.key};
      state = [
        for (final c in state)
          if (!keys.contains(c.key)) c,
        ...found,
      ];
    }
    if (changed) _schedulePersist();
  }

  void _schedulePersist() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), () {
      _saveTimer = null;
      _persistNow();
    });
  }

  void _persistNow() {
    final store = _store;
    if (store == null) return;
    unawaited(store.save(_entries.values, state));
  }
}
