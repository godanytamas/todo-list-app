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

  static void _changePending(int delta) {
    _inFlight += delta;
    scheduleMicrotask(() => _pending.value = _inFlight);
  }

  /// Az írás eredményét figyeli; hiba esetén jelzi, és a hívónak
  /// sikeresen visszatér, hogy ne legyen kezeletlen kivétel.
  ///
  /// A [path] (a dokumentum útvonala) alapján egy képernyő a saját
  /// dokumentumának hibáját is jelezheti.
  static Future<void> watch(Future<void> write, {String? path}) {
    _changePending(1);
    return write
        .catchError((Object e) {
          if (e is FirebaseException) {
            _controller.add(
              SyncError(code: e.code, message: e.message, path: path),
            );
          }
        })
        .whenComplete(() => _changePending(-1));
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
