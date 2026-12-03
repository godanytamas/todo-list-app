import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'note_live_session.dart';

/// Aki éppen szerkeszti a zárolt jegyzetet.
@immutable
class EditLockHolder {
  const EditLockHolder({required this.uid, required this.name});

  final String uid;
  final String name;
}

/// Szerkesztési zár a titkosított (jelszóval zárolt) jegyzetekhez.
///
/// Ezek tartalmát a szerver nem látja, így valós idejű összefésülés nem
/// lehetséges: egyszerre csak egy ember szerkesztheti, a többiek
/// olvasható nézetben látják, ki dolgozik rajta („X szerkeszti…”).
///
/// A zár a `/live/{noteId}/editor` alatt van: {uid, n: név, t: időbélyeg}.
/// A tulajdonos [heartbeat] időközönként frissíti; kapcsolat megszakadásakor
/// a szerver törli, és [staleAfter] után bárki átveheti.
class NoteEditLock {
  NoteEditLock({
    required FirebaseDatabase database,
    required String noteId,
    required this.uid,
    required this.name,
    this.heartbeat = const Duration(seconds: 30),
    this.staleAfter = const Duration(seconds: 90),
  }) : _ref = database.ref('${LivePaths.live(noteId)}/editor'),
       _offsetRef = database.ref('.info/serverTimeOffset');

  final String uid;
  final String name;
  final Duration heartbeat;
  final Duration staleAfter;
  final DatabaseReference _ref;
  final DatabaseReference _offsetRef;
  Timer? _timer;
  bool _held = false;
  int _offset = 0;

  bool get isHeld => _held;

  /// A zár tulajdonosa (null: szabad, vagy elavult).
  Stream<EditLockHolder?> watch() => _ref.onValue.map((event) {
    final v = event.snapshot.value;
    if (v is! Map) return null;
    if (_isStale(v)) return null;
    return EditLockHolder(
      uid: v['uid'] as String? ?? '',
      name: v['n'] as String? ?? '',
    );
  });

  bool _isStale(Map<Object?, Object?> v) {
    final t = (v['t'] as num?)?.toInt() ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch + _offset;
    return t < now - staleAfter.inMilliseconds;
  }

  /// A zár megszerzése; true, ha most már a miénk.
  Future<bool> acquire() async {
    try {
      final off = await _offsetRef.get();
      _offset = (off.value as num?)?.toInt() ?? 0;
    } catch (_) {}
    try {
      final result = await _ref.runTransaction((current) {
        if (current is Map && current['uid'] != uid && !_isStale(current)) {
          return Transaction.abort();
        }
        return Transaction.success({
          'uid': uid,
          'n': name,
          't': ServerValue.timestamp,
        });
      }, applyLocally: false);
      _held = result.committed;
    } catch (e) {
      debugPrint('NoteEditLock: $e');
      _held = false;
    }
    if (_held) {
      unawaited(_ref.onDisconnect().remove().catchError((Object _) {}));
      _timer?.cancel();
      _timer = Timer.periodic(heartbeat, (_) {
        unawaited(
          _ref.update({'t': ServerValue.timestamp}).catchError((Object _) {}),
        );
      });
    }
    return _held;
  }

  /// A zár elengedése (ha a miénk).
  Future<void> release() async {
    _timer?.cancel();
    _timer = null;
    if (!_held) return;
    _held = false;
    try {
      await _ref.runTransaction((current) {
        if (current is Map && current['uid'] == uid) {
          return Transaction.success(null);
        }
        return Transaction.abort();
      }, applyLocally: false);
      await _ref.onDisconnect().cancel();
    } catch (e) {
      debugPrint('NoteEditLock: $e');
    }
  }
}
