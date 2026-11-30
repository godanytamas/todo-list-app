import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'projects_providers.dart';

/// Az ebben a munkamenetben feloldott mappák kulcsai (mappa azonosító →
/// mappakulcs). Csak a memóriában vannak, és visszazáródnak, ha
/// [idleTimeout] ideig nincs aktivitás (háttérben töltött idő is
/// számít), vagy ha elhagyod a mappát.
class FolderKeys extends Notifier<Map<String, Uint8List>> {
  static Duration idleTimeout = const Duration(minutes: 5);

  Timer? _idle;
  DateTime _lastActivity = DateTime.now();

  @override
  Map<String, Uint8List> build() {
    ref.onDispose(() => _idle?.cancel());
    return const {};
  }

  void unlock(String listId, Uint8List key) {
    state = {...state, listId: key};
    touch();
  }

  void lock(String listId) {
    if (!state.containsKey(listId)) return;
    state = {...state}..remove(listId);
    if (state.isEmpty) _idle?.cancel();
  }

  /// Minden mappa zárolása, kivéve [except]-et (az éppen nyitott mappát).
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

final folderKeysProvider = NotifierProvider<FolderKeys, Map<String, Uint8List>>(
  FolderKeys.new,
);

/// A most feloldott mappák.
final unlockedFoldersProvider = Provider<Set<String>>(
  (ref) => ref.watch(folderKeysProvider).keys.toSet(),
);

/// A zárolt és most nem feloldott mappák: ezek feladatai sehol nem
/// látszanak (főoldal, keresés), amíg fel nem oldod őket.
final lockedListIdsProvider = Provider<Set<String>>((ref) {
  final lists = ref.watch(allListsByIdProvider).value ?? const {};
  final unlocked = ref.watch(unlockedFoldersProvider);
  return {
    for (final l in lists.values)
      if (l.isLocked && !unlocked.contains(l.id)) l.id,
  };
});

/// A titkosított (2. verziós zárú) mappák, vesszővel elválasztva (így a
/// figyelők csak tényleges változáskor épülnek újra).
final encryptedListIdsProvider = Provider<Set<String>>((ref) {
  final joined = ref.watch(
    allListsByIdProvider.select(
      (v) => ([
        for (final l in (v.value ?? const {}).values)
          if (l.lock?.encrypted ?? false) l.id,
      ]..sort()).join(','),
    ),
  );
  return joined.isEmpty ? const {} : joined.split(',').toSet();
});

/// A mappakulcs tárolása az eszköz kulcstartójában (iOS/macOS: Keychain,
/// Android: Keystore), biometrikus feloldáshoz.
abstract class FolderKeyStore {
  /// Elérhető-e az iCloud-kulcskarikás szinkronizálás (iOS, macOS).
  bool get canSync;
  Future<Uint8List?> read(String listId);

  /// Az iCloud-kulcskarikában (szinkronizálva) van-e a kulcs.
  Future<bool> isSynced(String listId);

  /// Mentés csak erre az eszközre, vagy [sync] esetén az iCloud-kulcskarikába
  /// (így az azonos Apple ID-s eszközökön is elérhető). A másik helyről
  /// törlődik.
  Future<void> save(String listId, Uint8List key, {bool sync = false});
  Future<void> delete(String listId);
}

class SecureFolderKeyStore implements FolderKeyStore {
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

  static String _key(String listId) => 'folderKey.$listId';
  static String _syncKey(String listId) => 'folderKeySync.$listId';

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
  Future<Uint8List?> read(String listId) async =>
      await _readFrom(_local, _key(listId)) ??
      (canSync ? await _readFrom(_synced, _syncKey(listId)) : null);

  @override
  Future<bool> isSynced(String listId) async =>
      canSync && await _readFrom(_synced, _syncKey(listId)) != null;

  @override
  Future<void> save(String listId, Uint8List key, {bool sync = false}) async {
    final value = base64.encode(key);
    if (sync && canSync) {
      await _synced.write(key: _syncKey(listId), value: value);
      await _safeDelete(_local, _key(listId));
    } else {
      await _local.write(key: _key(listId), value: value);
      if (canSync) await _safeDelete(_synced, _syncKey(listId));
    }
  }

  Future<void> _safeDelete(FlutterSecureStorage s, String key) async {
    try {
      await s.delete(key: key);
    } catch (_) {}
  }

  @override
  Future<void> delete(String listId) async {
    await _safeDelete(_local, _key(listId));
    if (canSync) await _safeDelete(_synced, _syncKey(listId));
  }
}

final folderKeyStoreProvider = Provider<FolderKeyStore>(
  (ref) => SecureFolderKeyStore(),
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
enum FolderResetError {
  wrongCode,
  expired,
  tooManyAttempts,
  noEmail,
  mailFailed,
  other,
}

class FolderResetException implements Exception {
  const FolderResetException(this.error, [this.detail = '']);

  final FolderResetError error;
  final String detail;

  @override
  String toString() => detail.isEmpty ? error.name : detail;

  static FolderResetException from(Object e) {
    if (e is FolderResetException) return e;
    if (e is FirebaseFunctionsException) {
      return FolderResetException(switch (e.code) {
        'permission-denied' => FolderResetError.wrongCode,
        'deadline-exceeded' => FolderResetError.expired,
        'resource-exhausted' => FolderResetError.tooManyAttempts,
        'unavailable' => FolderResetError.mailFailed,
        'failed-precondition' when e.message == 'no-email' =>
          FolderResetError.noEmail,
        _ => FolderResetError.other,
      }, e.message ?? e.code);
    }
    return FolderResetException(FolderResetError.other, '$e');
  }
}

/// A mappakulcs letétje és az elfelejtett jelszó (Cloud Function + KMS).
abstract class FolderResetService {
  /// A mappakulcs lezárt példányának elhelyezése a szerveren (Cloud KMS);
  /// null kulccsal törlés.
  Future<void> escrow(String listId, Uint8List? key);

  /// Kódot küld a fiók e-mail címére; a (részben elrejtett) címet adja.
  Future<String> requestCode(String listId);

  /// Helyes kódra a letétbe helyezett mappakulcs (null, ha nincs letét).
  Future<Uint8List?> confirm(String listId, String code);
}

class CloudFolderResetService implements FolderResetService {
  FirebaseFunctions get _fn =>
      FirebaseFunctions.instanceFor(region: 'europe-west1');

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      return (await _fn.httpsCallable(name).call<Object?>(data)).data;
    } catch (e) {
      throw FolderResetException.from(e);
    }
  }

  @override
  Future<void> escrow(String listId, Uint8List? key) => _call(
    'escrowFolderKey',
    {'listId': listId, 'key': key == null ? null : base64.encode(key)},
  );

  @override
  Future<String> requestCode(String listId) async {
    final data = await _call('requestFolderReset', {'listId': listId});
    return data is Map ? '${data['email'] ?? ''}' : '';
  }

  @override
  Future<Uint8List?> confirm(String listId, String code) async {
    final data = await _call('confirmFolderReset', {
      'listId': listId,
      'code': code,
    });
    final key = data is Map ? data['key'] : null;
    return key is String ? base64.decode(key) : null;
  }
}

final folderResetServiceProvider = Provider<FolderResetService>(
  (ref) => CloudFolderResetService(),
);
