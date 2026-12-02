import 'dart:convert';
import 'dart:typed_data';

import '../../../core/crypto/note_crypto.dart';

/// Egy jegyzet jelszavas zárja.
///
/// A jegyzetkulcs a jelszóból származtatott kulccsal lezárva
/// ([wrappedKey]); helyes jelszóval kinyitható, a jelszót magát nem
/// tároljuk. A jegyzet tartalma a jegyzetkulccsal titkosított.
class NoteLock {
  const NoteLock({
    required this.salt,
    required this.iterations,
    required this.wrappedKey,
  });

  final String salt;
  final int iterations;

  /// A jelszóval lezárt jegyzetkulcs.
  final Sealed wrappedKey;

  static const _aad = 'alpha-plus/note-key';

  /// Új boríték a [noteKey] jegyzetkulcshoz a megadott jelszóval.
  static Future<NoteLock> wrap(String password, Uint8List noteKey) async {
    final salt = NoteCrypto.randomBytes(16);
    final iterations = NoteCrypto.iterations;
    final kek = await NoteCrypto.deriveKey(password, salt, iterations);
    return NoteLock(
      salt: base64.encode(salt),
      iterations: iterations,
      wrappedKey: NoteCrypto.seal(kek, noteKey, aad: _aad),
    );
  }

  /// A jegyzetkulcs a jelszóval; hibás jelszónál null.
  Future<Uint8List?> unwrap(String password) async {
    final kek = await NoteCrypto.deriveKey(
      password,
      base64.decode(salt),
      iterations,
    );
    return NoteCrypto.open(kek, wrappedKey, aad: _aad);
  }

  Map<String, Object?> toMap() => {
    'v': 3,
    'salt': salt,
    'iterations': iterations,
    'wrappedKey': wrappedKey.toMap(),
  };

  static NoteLock? fromMap(Object? value) {
    if (value is! Map) return null;
    final salt = value['salt'], it = value['iterations'];
    final wrapped = Sealed.fromMap(value['wrappedKey']);
    if (salt is! String || wrapped == null) return null;
    return NoteLock(
      salt: salt,
      iterations: it is num ? it.toInt() : NoteCrypto.iterations,
      wrappedKey: wrapped,
    );
  }
}
