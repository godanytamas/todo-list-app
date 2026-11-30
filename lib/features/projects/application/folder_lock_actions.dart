import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/crypto/folder_crypto.dart';
import '../../tasks/application/tasks_providers.dart';
import '../domain/folder_lock.dart';
import '../domain/project_list.dart';
import 'folder_lock_providers.dart';
import 'projects_providers.dart';

/// A mappazár műveletei (a felülettől függetlenül).
class FolderLockActions {
  FolderLockActions(this._ref);

  final Ref _ref;

  FolderKeys get _keys => _ref.read(folderKeysProvider.notifier);

  Future<void> _rememberOnDevice(
    String listId,
    Uint8List key,
    bool on, {
    bool sync = false,
  }) {
    final store = _ref.read(folderKeyStoreProvider);
    return on ? store.save(listId, key, sync: sync) : store.delete(listId);
  }

  /// Zár bekapcsolása (vagy régi zár átállítása): új mappakulcs, a
  /// feladatok titkosítása, a kulcs letétbe helyezése. Hamisat ad, ha a
  /// letét nem sikerült (ilyenkor az e-mailes visszaállítás nem működik).
  Future<bool> enable(
    ProjectList list,
    String password, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final tasks = await _ref
        .read(tasksRepositoryProvider)
        .watchByList(list.id)
        .first;
    final key = FolderCrypto.newKey();
    final lock = await FolderLock.wrap(password, key);
    _keys.unlock(list.id, key);
    var escrowed = true;
    try {
      await _ref.read(folderResetServiceProvider).escrow(list.id, key);
    } catch (_) {
      escrowed = false;
    }
    await _ref.read(listsRepositoryProvider).setLock(list.id, lock);
    await _ref
        .read(tasksRepositoryProvider)
        .rewriteList(list.id, tasks, key: key);
    await _rememberOnDevice(list.id, key, biometric, sync: sync);
    return escrowed;
  }

  /// Jelszó módosítása feloldott mappán (az adatot nem kell újra
  /// titkosítani, csak a borítékot cseréljük).
  Future<void> changePassword(
    ProjectList list,
    String password, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final key = _ref.read(folderKeysProvider)[list.id];
    if (key == null) throw StateError('folder-locked');
    final lock = await FolderLock.wrap(password, key);
    await _ref.read(listsRepositoryProvider).setLock(list.id, lock);
    await _rememberOnDevice(list.id, key, biometric, sync: sync);
  }

  /// Feloldás jelszóval; hibás jelszónál hamis. Régi (titkosítás nélküli)
  /// zárat helyes jelszóval titkosítottra állít át.
  Future<bool> unlockWithPassword(
    ProjectList list,
    String password, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final lock = list.lock;
    if (lock == null) return true;
    final key = await lock.unwrap(password);
    if (key == null) return false;
    if (key.isEmpty) {
      await enable(list, password, biometric: biometric, sync: sync);
      return true;
    }
    _keys.unlock(list.id, key);
    await _rememberOnDevice(list.id, key, biometric, sync: sync);
    return true;
  }

  /// Van-e ezen az eszközön biometrikus feloldáshoz elmentett kulcs.
  Future<bool> hasDeviceKey(ProjectList list) async {
    if (!(list.lock?.encrypted ?? false)) return false;
    if (!await _ref.read(biometricGateProvider).available()) return false;
    return await _ref.read(folderKeyStoreProvider).read(list.id) != null;
  }

  /// Az iCloud-kulcskarikában szinkronizálva van-e a mappa kulcsa.
  Future<bool> isKeySynced(ProjectList list) =>
      _ref.read(folderKeyStoreProvider).isSynced(list.id);

  /// Feloldás Face ID / Touch ID-val az eszközön tárolt kulccsal.
  Future<bool> unlockWithBiometrics(ProjectList list, String reason) async {
    final key = await _ref.read(folderKeyStoreProvider).read(list.id);
    if (key == null) return false;
    if (!await _ref.read(biometricGateProvider).authenticate(reason)) {
      return false;
    }
    _keys.unlock(list.id, key);
    return true;
  }

  void lockNow(ProjectList list) => _keys.lock(list.id);

  /// Zár kikapcsolása: a feladatok visszafejtve kerülnek vissza, a kulcs
  /// törlődik az eszközről és a letétből.
  Future<void> disable(ProjectList list) async {
    final repo = _ref.read(tasksRepositoryProvider);
    final tasks = await repo.watchByList(list.id).first;
    await repo.rewriteList(list.id, tasks);
    await _ref.read(listsRepositoryProvider).setLock(list.id, null);
    await _ref.read(folderKeyStoreProvider).delete(list.id);
    unawaited(
      _ref
          .read(folderResetServiceProvider)
          .escrow(list.id, null)
          .catchError((Object _) {}),
    );
    _keys.lock(list.id);
  }

  /// Elfelejtett jelszó: a kóddal a szerver visszaadja a letétbe helyezett
  /// mappakulcsot, amit az új jelszóval zárunk le.
  Future<void> resetWithCode(
    ProjectList list,
    String code,
    String newPassword, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final key = await _ref
        .read(folderResetServiceProvider)
        .confirm(list.id, code);
    if (key == null) {
      // Régi zárnál nincs letét, de a feladatok sincsenek titkosítva.
      if (list.lock?.encrypted ?? false) {
        throw const FolderResetException(FolderResetError.other, 'no-escrow');
      }
      await enable(list, newPassword, biometric: biometric, sync: sync);
      return;
    }
    final lock = await FolderLock.wrap(newPassword, key);
    await _ref.read(listsRepositoryProvider).setLock(list.id, lock);
    _keys.unlock(list.id, key);
    await _rememberOnDevice(list.id, key, biometric, sync: sync);
  }
}

final folderLockActionsProvider = Provider<FolderLockActions>(
  FolderLockActions.new,
);
