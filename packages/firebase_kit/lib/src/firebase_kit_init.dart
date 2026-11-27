import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// A Firebase egyszeri inicializálása.
abstract final class FirebaseKit {
  static bool _initialized = false;

  /// Inicializálja a Firebase-t a megadott [options] alapján, és bekapcsolja
  /// a Firestore offline gyorsítótárat, hogy az app hálózat nélkül is
  /// működjön, a változások pedig visszatéréskor szinkronizálódjanak.
  static Future<void> initialize({
    required FirebaseOptions options,
    bool offlinePersistence = true,
  }) async {
    if (_initialized) return;
    await Firebase.initializeApp(options: options);
    FirebaseFirestore.instance.settings = Settings(
      persistenceEnabled: offlinePersistence,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    _initialized = true;
    debugPrint('[firebase_kit] Firebase inicializálva (${options.projectId})');
  }
}
