import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// A szerver által elutasított írások (pl. hiányzó jogosultság) jelzése.
///
/// Az írásokat offline-barát módon nem várjuk meg, ezért a hibák egyébként
/// csendben elvesznének; így az app meg tudja mutatni őket.
abstract final class SyncErrors {
  static final _controller = StreamController<SyncError>.broadcast();

  static Stream<SyncError> get stream => _controller.stream;

  /// A szerver által még vissza nem igazolt írások száma (offline módban
  /// ezek várnak a kapcsolatra). A változás a következő mikrotaszkban
  /// jelenik meg, így build közben indított írás sem okoz gondot.
  static ValueListenable<int> get pending => _pending;
  static final _pending = ValueNotifier<int>(0);
  static int _inFlight = 0;

  /// Azok a dokumentumok (útvonal), amelyeknek van még vissza nem igazolt
  /// írása. A saját írások követéséből jön (nem a Firestore metaadataiból),
  /// így a visszaigazolás után biztosan kiürül.
  static ValueListenable<Set<String>> get pendingPaths => _pendingPaths;
  static final _pendingPaths = ValueNotifier<Set<String>>(const {});
  static final _byPath = <String, int>{};

  static void _changePending(int delta, String? path) {
    _inFlight += delta;
    if (path != null) {
      final n = (_byPath[path] ?? 0) + delta;
      if (n <= 0) {
        _byPath.remove(path);
      } else {
        _byPath[path] = n;
      }
    }
    scheduleMicrotask(() {
      _pending.value = _inFlight;
      final paths = _byPath.keys.toSet();
      if (!setEquals(paths, _pendingPaths.value)) _pendingPaths.value = paths;
    });
  }

  /// Az írás eredményét figyeli; hiba esetén jelzi, és a hívónak
  /// sikeresen visszatér, hogy ne legyen kezeletlen kivétel.
  ///
  /// A [path] (a dokumentum útvonala) alapján egy képernyő a saját
  /// dokumentumának hibáját is jelezheti.
  static Future<void> watch(Future<void> write, {String? path}) {
    _changePending(1, path);
    return write
        .catchError((Object e) {
          if (e is FirebaseException) {
            _controller.add(
              SyncError(code: e.code, message: e.message, path: path),
            );
          }
        })
        .whenComplete(() => _changePending(-1, path));
  }
}

/// Egy elutasított írás (pl. `permission-denied`).
class SyncError {
  const SyncError({required this.code, this.message, this.path});

  final String code;
  final String? message;

  /// Az elutasított írás dokumentuma (ha ismert).
  final String? path;
}
