import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/sync_journal.dart';

/// A szinkron napló és a még el nem döntött ütközések tárolása az eszközön
/// (felhasználónként), hogy az app újraindítása után se vesszenek el.
class SyncJournalStore {
  SyncJournalStore(this._prefs, this._uid);

  final SharedPreferences _prefs;
  final String _uid;

  String get _entriesKey => 'syncJournal.$_uid';
  String get _conflictsKey => 'syncConflicts.$_uid';

  List<SyncJournalEntry> loadEntries() => [
    for (final j in _list(_entriesKey)) ?SyncJournalEntry.fromJson(j),
  ];

  List<SyncConflict> loadConflicts() => [
    for (final j in _list(_conflictsKey)) ?SyncConflict.fromJson(j),
  ];

  Future<void> save(
    Iterable<SyncJournalEntry> entries,
    Iterable<SyncConflict> conflicts,
  ) async {
    await _prefs.setString(
      _entriesKey,
      jsonEncode([for (final e in entries) e.toJson()]),
    );
    await _prefs.setString(
      _conflictsKey,
      jsonEncode([for (final c in conflicts) c.toJson()]),
    );
  }

  List<Object?> _list(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return const [];
    try {
      final v = jsonDecode(raw);
      return v is List ? v : const [];
    } catch (_) {
      return const [];
    }
  }
}
