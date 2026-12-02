import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'notes_providers.dart';

/// Az ebben a munkamenetben feloldott jegyzetek kulcsai (jegyzet
/// azonosító → jegyzetkulcs). Csak a memóriában vannak, és visszazáródnak, ha
/// [idleTimeout] ideig nincs aktivitás (háttérben töltött idő is
/// számít), vagy ha elhagyod a jegyzetet.
class NoteKeys extends Notifier<Map<String, Uint8List>> {
  static Duration idleTimeout = const Duration(minutes: 5);

  Timer? _idle;
  DateTime _lastActivity = DateTime.now();

  @override
  Map<String, Uint8List> build() {
    ref.onDispose(() => _idle?.cancel());
    return const {};
  }

  void unlock(String noteId, Uint8List key) {
    state = {...state, noteId: key};
    touch();
  }

  void lock(String noteId) {
    if (!state.containsKey(noteId)) return;
    state = {...state}..remove(noteId);
    if (state.isEmpty) _idle?.cancel();
  }

  /// Minden jegyzet zárolása, kivéve [except]-et (az éppen nyitottat).
  void lockAll({String? except}) {
    if (state.keys.every((id) => id == except)) return;
    state = {
      for (final e in state.entries)
        if (e.key == except) e.key: e.value,
    };
    if (state.isEmpty) _idle?.cancel();
  }

  /// Felhasználói aktivitás: az inaktivitási idő újraindul.
  void touch() {
    if (state.isEmpty) return;
    _lastActivity = DateTime.now();
    _idle?.cancel();
    _idle = Timer(idleTimeout, lockAll);
  }

  /// Visszatéréskor (pl. a háttérből): ha közben lejárt az idő, zárol.
  void checkIdle() {
    if (state.isEmpty) return;
    final idle = DateTime.now().difference(_lastActivity);
    if (idle >= idleTimeout) {
      lockAll();
    } else {
      _idle?.cancel();
      _idle = Timer(idleTimeout - idle, lockAll);
    }
  }
}

final noteKeysProvider = NotifierProvider<NoteKeys, Map<String, Uint8List>>(
  NoteKeys.new,
);

/// A most feloldott jegyzetek.
final unlockedNotesProvider = Provider<Set<String>>(
  (ref) => ref.watch(noteKeysProvider).keys.toSet(),
);

/// A zárolt és most nem feloldott jegyzetek.
final lockedNoteIdsProvider = Provider<Set<String>>((ref) {
  final notes = ref.watch(allNotesByIdProvider).value ?? const {};
  final unlocked = ref.watch(unlockedNotesProvider);
  return {
    for (final n in notes.values)
      if (n.isLocked && !unlocked.contains(n.id)) n.id,
  };
});

/// A jegyzetkulcs tárolása az eszköz kulcstartójában (iOS/macOS: Keychain,
/// Android: Keystore), biometrikus feloldáshoz.
abstract class NoteKeyStore {
  /// Elérhető-e az iCloud-kulcskarikás szinkronizálás (iOS, macOS).
  bool get canSync;
  Future<Uint8List?> read(String noteId);

  /// Az iCloud-kulcskarikában (szinkronizálva) van-e a kulcs.
  Future<bool> isSynced(String noteId);

  /// Mentés csak erre az eszközre, vagy [sync] esetén az iCloud-kulcskarikába
  /// (így az azonos Apple ID-s eszközökön is elérhető). A másik helyről
  /// törlődik.
  Future<void> save(String noteId, Uint8List key, {bool sync = false});
  Future<void> delete(String noteId);
}

class SecureNoteKeyStore implements NoteKeyStore {
  // Csak ezen az eszközön, feloldott állapotban olvasható (nem szinkronizál
  // iCloudba). macOS-en a régi (fájl alapú) kulcskarika.
  static const _local = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    mOptions: MacOsOptions(
      usesDataProtectionKeychain: false,
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  // iCloud-kulcskarika: az azonos Apple ID-s iPhone, iPad és Mac között
  // szinkronizál (végpontig titkosítva). macOS-en ehhez a modern kulcskarika
  // és a keychain-access-groups jogosultság kell.
  static const _synced = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked,
      synchronizable: true,
    ),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.unlocked,
      synchronizable: true,
    ),
  );

  static String _key(String noteId) => 'noteKey.$noteId';
  static String _syncKey(String noteId) => 'noteKeySync.$noteId';

  @override
  bool get canSync =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  Future<Uint8List?> _readFrom(FlutterSecureStorage s, String key) async {
    try {
      final v = await s.read(key: key);
      return v == null ? null : base64.decode(v);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List?> read(String noteId) async =>
      await _readFrom(_local, _key(noteId)) ??
      (canSync ? await _readFrom(_synced, _syncKey(noteId)) : null);

  @override
  Future<bool> isSynced(String noteId) async =>
      canSync && await _readFrom(_synced, _syncKey(noteId)) != null;

  @override
  Future<void> save(String noteId, Uint8List key, {bool sync = false}) async {
    final value = base64.encode(key);
    if (sync && canSync) {
      await _synced.write(key: _syncKey(noteId), value: value);
      await _safeDelete(_local, _key(noteId));
    } else {
      await _local.write(key: _key(noteId), value: value);
      if (canSync) await _safeDelete(_synced, _syncKey(noteId));
    }
  }

  Future<void> _safeDelete(FlutterSecureStorage s, String key) async {
    try {
      await s.delete(key: key);
    } catch (_) {}
  }

  @override
  Future<void> delete(String noteId) async {
    await _safeDelete(_local, _key(noteId));
    if (canSync) await _safeDelete(_synced, _syncKey(noteId));
  }
}

final noteKeyStoreProvider = Provider<NoteKeyStore>(
  (ref) => SecureNoteKeyStore(),
);

/// Biometrikus azonosítás (Face ID / Touch ID / ujjlenyomat, ennek
/// hiányában az eszköz kódja).
abstract class BiometricGate {
  Future<bool> available();
  Future<bool> authenticate(String reason);
}

class LocalBiometricGate implements BiometricGate {
  final _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason);
    } catch (_) {
      return false;
    }
  }
}

final biometricGateProvider = Provider<BiometricGate>(
  (ref) => LocalBiometricGate(),
);

/// A visszaállítás hibája (a felületen érthető üzenethez).
enum NoteResetError {
  wrongCode,
  expired,
  tooManyAttempts,
  noEmail,
  mailFailed,
  other,
}

class NoteResetException implements Exception {
  const NoteResetException(this.error, [this.detail = '']);

  final NoteResetError error;
  final String detail;

  @override
  String toString() => detail.isEmpty ? error.name : detail;

  static NoteResetException from(Object e) {
    if (e is NoteResetException) return e;
    if (e is FirebaseFunctionsException) {
      return NoteResetException(switch (e.code) {
        'permission-denied' => NoteResetError.wrongCode,
        'deadline-exceeded' => NoteResetError.expired,
        'resource-exhausted' => NoteResetError.tooManyAttempts,
        'unavailable' => NoteResetError.mailFailed,
        'failed-precondition' when e.message == 'no-email' =>
          NoteResetError.noEmail,
        _ => NoteResetError.other,
      }, e.message ?? e.code);
    }
    return NoteResetException(NoteResetError.other, '$e');
  }
}

/// A jegyzetkulcs letétje és az elfelejtett jelszó (Cloud Function + KMS).
abstract class NoteResetService {
  /// A jegyzetkulcs lezárt példányának elhelyezése a szerveren (Cloud KMS);
  /// null kulccsal törlés.
  Future<void> escrow(String noteId, Uint8List? key);

  /// Kódot küld a fiók e-mail címére; a (részben elrejtett) címet adja.
  Future<String> requestCode(String noteId);

  /// Helyes kódra a letétbe helyezett jegyzetkulcs (null, ha nincs letét).
  Future<Uint8List?> confirm(String noteId, String code);
}

class CloudNoteResetService implements NoteResetService {
  FirebaseFunctions get _fn =>
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      return (await _fn.httpsCallable(name).call<Object?>(data)).data;
    } catch (e) {
      throw NoteResetException.from(e);
    }
  }

  @override
  Future<void> escrow(String noteId, Uint8List? key) => _call('escrowNoteKey', {
    'noteId': noteId,
    'key': key == null ? null : base64.encode(key),
  });

  @override
  Future<String> requestCode(String noteId) async {
    final data = await _call('requestNoteReset', {'noteId': noteId});
    return data is Map ? '${data['email'] ?? ''}' : '';
  }

  @override
  Future<Uint8List?> confirm(String noteId, String code) async {
    final data = await _call('confirmNoteReset', {
      'noteId': noteId,
      'code': code,
    });
    final key = data is Map ? data['key'] : null;
    return key is String ? base64.decode(key) : null;
  }
}

final noteResetServiceProvider = Provider<NoteResetService>(
  (ref) => CloudNoteResetService(),
);
