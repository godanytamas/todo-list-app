import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// A szerver által elutasított írások (pl. hiányzó jogosultság) jelzése.
///
/// Az írásokat offline-barát módon nem várjuk meg, ezért a hibák egyébként
/// csendben elvesznének; így az app meg tudja mutatni őket.
abstract final class SyncErrors {
  static final _controller = StreamController<SyncError>.broadcast();

  static Stream<SyncError> get stream => _controller.stream;

  /// Az írás eredményét figyeli; hiba esetén jelzi, és a hívónak
  /// sikeresen visszatér, hogy ne legyen kezeletlen kivétel.
  static Future<void> watch(Future<void> write) => write.catchError((
        Object e,
      ) {
        if (e is FirebaseException) {
          _controller.add(SyncError(code: e.code, message: e.message));
        }
      });
}

/// Egy elutasított írás (pl. `permission-denied`).
class SyncError {
  const SyncError({required this.code, this.message});

  final String code;
  final String? message;
}
