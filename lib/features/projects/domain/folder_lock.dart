import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../../core/crypto/folder_crypto.dart';

/// Egy mappa jelszavas zárja.
///
/// 2. verzió (titkosított mappa): a mappakulcs a jelszóból származtatott
/// kulccsal lezárva ([wrappedKey]); helyes jelszóval kinyitható, a jelszót
/// magát nem tároljuk. 1. verzió (régi): csak a jelszó lenyomata, a
/// feladatok nincsenek titkosítva; feloldáskor átáll 2. verzióra.
class FolderLock {
  const FolderLock({
    required this.salt,
    required this.iterations,
    this.wrappedKey,
    this.hash,
  });

  final String salt;
  final int iterations;

  /// A jelszóval lezárt mappakulcs (2. verzió).
  final Sealed? wrappedKey;

  /// A jelszó lenyomata (1. verzió).
  final String? hash;

  /// A mappa feladatai titkosítva vannak.
  bool get encrypted => wrappedKey != null;

  static const _aad = 'alpha-plus/folder-key';

  /// Új boríték a [folderKey] mappakulcshoz a megadott jelszóval.
  static Future<FolderLock> wrap(String password, Uint8List folderKey) async {
    final salt = FolderCrypto.randomBytes(16);
    final iterations = FolderCrypto.iterations;
    final kek = await FolderCrypto.deriveKey(password, salt, iterations);
    return FolderLock(
      salt: base64.encode(salt),
      iterations: iterations,
      wrappedKey: FolderCrypto.seal(kek, folderKey, aad: _aad),
    );
  }

  /// A mappakulcs a jelszóval; hibás jelszónál null. Régi (1. verziós)
  /// zárnál helyes jelszóra üres kulcsot ad (jelzés az átállításhoz).
  Future<Uint8List?> unwrap(String password) async {
    final wrapped = wrappedKey;
    if (wrapped == null) {
      return _legacyVerify(password) ? Uint8List(0) : null;
    }
    final kek = await FolderCrypto.deriveKey(
      password,
      base64.decode(salt),
      iterations,
    );
    return FolderCrypto.open(kek, wrapped, aad: _aad);
  }

  bool _legacyVerify(String password) {
    List<int> bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < iterations; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Url.encode(bytes) == hash;
  }

  Map<String, Object?> toMap() => {
    'v': encrypted ? 2 : 1,
    'salt': salt,
    'iterations': iterations,
    if (wrappedKey != null) 'wrappedKey': wrappedKey!.toMap(),
    if (hash != null) 'hash': hash,
  };

  static FolderLock? fromMap(Object? value) {
    if (value is! Map) return null;
    final salt = value['salt'], it = value['iterations'];
    if (salt is! String) return null;
    final wrapped = Sealed.fromMap(value['wrappedKey']);
    final hash = value['hash'];
    if (wrapped == null && hash is! String) return null;
    return FolderLock(
      salt: salt,
      iterations: it is num ? it.toInt() : 20000,
      wrappedKey: wrapped,
      hash: hash is String ? hash : null,
    );
  }
}
