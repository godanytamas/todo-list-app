import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/crypto/note_crypto.dart';
import '../data/notes_repository.dart';
import '../domain/note_lock.dart';
import '../domain/project_note.dart';
import '../../subscription/application/subscription_providers.dart';
import 'note_lock_providers.dart';
import 'notes_providers.dart';

/// A jegyzetzár műveletei (a felülettől függetlenül).
class NoteLockActions {
  NoteLockActions(this._ref);

  final Ref _ref;

  NoteKeys get _keys => _ref.read(noteKeysProvider.notifier);

  Future<void> _rememberOnDevice(
    String noteId,
    Uint8List key,
    bool on, {
    bool sync = false,
  }) {
    final store = _ref.read(noteKeyStoreProvider);
    return on ? store.save(noteId, key, sync: sync) : store.delete(noteId);
  }

  /// Zár bekapcsolása: új jegyzetkulcs, a tartalom titkosítása, a kulcs
  /// letétbe helyezése. Hamisat ad, ha a letét nem sikerült (ilyenkor az
  /// e-mailes visszaállítás nem működik).
  Future<bool> enable(
    ProjectNote note,
    String password, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final key = NoteCrypto.newKey();
    final lock = await NoteLock.wrap(password, key);
    _keys.unlock(note.id, key);
    var escrowed = true;
    // Szerveres kulcsletét (elfelejtett jelszóhoz, több eszközhöz) csak
    // fizetős csomagban; free-ben a zár egy eszközhöz kötött.
    if (_ref.read(myLimitsProvider).noteKeySync) {
      try {
        await _ref.read(noteResetServiceProvider).escrow(note.id, key);
      } catch (_) {
        escrowed = false;
      }
    }
    final content = note.content ?? '';
    await _ref
        .read(notesRepositoryProvider)
        .setLock(
          note,
          lock,
          content: content,
          plain: notePlainText(content),
          key: key,
        );
    await _rememberOnDevice(note.id, key, biometric, sync: sync);
    return escrowed;
  }

  /// Jelszó módosítása feloldott jegyzeten (a tartalmat nem kell újra
  /// titkosítani, csak a borítékot cseréljük).
  Future<void> changePassword(
    ProjectNote note,
    String password, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final key = _ref.read(noteKeysProvider)[note.id];
    if (key == null) throw StateError('note-locked');
    final lock = await NoteLock.wrap(password, key);
    await _ref.read(notesRepositoryProvider).replaceLock(note.id, lock);
    await _rememberOnDevice(note.id, key, biometric, sync: sync);
  }

  /// Feloldás jelszóval; hibás jelszónál hamis.
  Future<bool> unlockWithPassword(
    ProjectNote note,
    String password, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final lock = note.lock;
    if (lock == null) return true;
    final key = await lock.unwrap(password);
    if (key == null) return false;
    _keys.unlock(note.id, key);
    await _rememberOnDevice(note.id, key, biometric, sync: sync);
    return true;
  }

  /// Van-e ezen az eszközön biometrikus feloldáshoz elmentett kulcs.
  Future<bool> hasDeviceKey(ProjectNote note) async {
    if (!note.isLocked) return false;
    if (!await _ref.read(biometricGateProvider).available()) return false;
    return await _ref.read(noteKeyStoreProvider).read(note.id) != null;
  }

  /// Az iCloud-kulcskarikában szinkronizálva van-e a jegyzet kulcsa.
  Future<bool> isKeySynced(ProjectNote note) =>
      _ref.read(noteKeyStoreProvider).isSynced(note.id);

  /// Feloldás Face ID / Touch ID-val az eszközön tárolt kulccsal.
  Future<bool> unlockWithBiometrics(ProjectNote note, String reason) async {
    final key = await _ref.read(noteKeyStoreProvider).read(note.id);
    if (key == null) return false;
    if (!await _ref.read(biometricGateProvider).authenticate(reason)) {
      return false;
    }
    _keys.unlock(note.id, key);
    return true;
  }

  void lockNow(ProjectNote note) => _keys.lock(note.id);

  /// Zár kikapcsolása (feloldott jegyzeten): a tartalom visszafejtve kerül
  /// vissza, a kulcs törlődik az eszközről és a letétből.
  Future<void> disable(ProjectNote note) async {
    final key = _ref.read(noteKeysProvider)[note.id];
    if (key == null) throw StateError('note-locked');
    final content = NotesRepository.open(note, key) ?? '';
    await _ref
        .read(notesRepositoryProvider)
        .setLock(note, null, content: content, plain: notePlainText(content));
    await _ref.read(noteKeyStoreProvider).delete(note.id);
    unawaited(
      _ref
          .read(noteResetServiceProvider)
          .escrow(note.id, null)
          .catchError((Object _) {}),
    );
    _keys.lock(note.id);
  }

  /// Elfelejtett jelszó: a kóddal a szerver visszaadja a letétbe helyezett
  /// jegyzetkulcsot, amit az új jelszóval zárunk le.
  Future<void> resetWithCode(
    ProjectNote note,
    String code,
    String newPassword, {
    bool biometric = false,
    bool sync = false,
  }) async {
    final key = await _ref
        .read(noteResetServiceProvider)
        .confirm(note.id, code);
    if (key == null) {
      throw const NoteResetException(NoteResetError.other, 'no-escrow');
    }
    final lock = await NoteLock.wrap(newPassword, key);
    await _ref.read(notesRepositoryProvider).replaceLock(note.id, lock);
    _keys.unlock(note.id, key);
    await _rememberOnDevice(note.id, key, biometric, sync: sync);
  }
}

final noteLockActionsProvider = Provider<NoteLockActions>(NoteLockActions.new);
