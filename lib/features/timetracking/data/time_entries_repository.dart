import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_kit/firebase_kit.dart';

import '../domain/time_entry.dart';

/// A ráfordított idő bejegyzéseinek írása a feladat dokumentumába
/// (`tasks/{id}.timeEntries`). Az írás `arrayUnion` / `arrayRemove`, így
/// nem ütközik a feladat szerkesztésével, sem más tagok rögzítésével.
class TimeEntriesRepository {
  TimeEntriesRepository(UserScopedStore store)
    : uid = store.uid,
      _col = store.rootCollection<Map<String, dynamic>>(
        'tasks',
        fromFirestore: (_, d) => d,
        toFirestore: (d) => d,
      );

  /// A bejelentkezett felhasználó; a bejegyzés az ő nevén készül.
  final String uid;
  final TypedCollection<Map<String, dynamic>> _col;

  /// Új bejegyzés a feladathoz.
  Future<TimeEntry> add(
    String taskId, {
    required int minutes,
    required DateTime day,
    String note = '',
    DateTime? now,
  }) async {
    final at = now ?? DateTime.now();
    final entry = TimeEntry(
      id: '${at.microsecondsSinceEpoch.toRadixString(36)}-$uid',
      uid: uid,
      minutes: minutes,
      day: DateTime(day.year, day.month, day.day),
      note: note.trim(),
      createdAt: at.millisecondsSinceEpoch,
    );
    await _col.update(taskId, {
      'timeEntries': FieldValue.arrayUnion([entry.toMap()]),
    });
    return entry;
  }

  /// Bejegyzés törlése (csak a sajátját törli a felület).
  Future<void> remove(String taskId, TimeEntry entry) => _col.update(taskId, {
    'timeEntries': FieldValue.arrayRemove([entry.toMap()]),
  });
}
