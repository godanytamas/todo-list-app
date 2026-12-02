import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart';

/// Titkosítási alapműveletek a zárolt jegyzetekhez.
///
/// Borítékos titkosítás: minden zárolt jegyzet egy véletlen, 256 bites
/// jegyzetkulccsal titkosítja a tartalmát (AES-256-GCM). A jegyzetkulcsot
/// a jelszóból PBKDF2-vel származtatott kulcs zárja le („boríték”), ezen
/// kívül az eszköz kulcstartójában és a szerveren (Cloud KMS) is van
/// egy-egy lezárt példánya.
abstract final class NoteCrypto {
  /// PBKDF2-HMAC-SHA256 körök száma új borítéknál. Tesztben csökkenthető.
  static int iterations = 210000;

  static final _random = Random.secure();

  static Uint8List randomBytes(int length) =>
      Uint8List.fromList(List.generate(length, (_) => _random.nextInt(256)));

  /// Új, véletlen jegyzetkulcs.
  static Uint8List newKey() => randomBytes(32);

  /// Jelszóból származtatott kulcs. Sok körnél külön szálon fut, hogy a
  /// felület ne akadjon meg.
  static Future<Uint8List> deriveKey(
    String password,
    Uint8List salt,
    int iterations,
  ) {
    final args = (password: password, salt: salt, iterations: iterations);
    if (iterations < 50000) return SynchronousFuture(_pbkdf2(args));
    return compute(_pbkdf2, args);
  }

  static Uint8List _pbkdf2(
    ({String password, Uint8List salt, int iterations}) a,
  ) {
    final kdf = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(a.salt, a.iterations, 32));
    return kdf.process(Uint8List.fromList(utf8.encode(a.password)));
  }

  /// AES-256-GCM titkosítás; az [aad] a titkosított adathoz kötött, nem
  /// titkos kiegészítés (pl. a jegyzet azonosítója).
  static Sealed seal(Uint8List key, List<int> plain, {String aad = ''}) {
    final nonce = randomBytes(12);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(
          KeyParameter(key),
          128,
          nonce,
          Uint8List.fromList(utf8.encode(aad)),
        ),
      );
    return Sealed(nonce, cipher.process(Uint8List.fromList(plain)));
  }

  /// Visszafejtés; hibás kulcsnál vagy sérült adatnál null.
  static Uint8List? open(Uint8List key, Sealed sealed, {String aad = ''}) {
    try {
      final cipher = GCMBlockCipher(AESEngine())
        ..init(
          false,
          AEADParameters(
            KeyParameter(key),
            128,
            sealed.nonce,
            Uint8List.fromList(utf8.encode(aad)),
          ),
        );
      return cipher.process(sealed.data);
    } on InvalidCipherTextException {
      return null;
    } on ArgumentError {
      return null;
    }
  }
}

/// Titkosított adat a hozzá tartozó egyszer használatos nonce-szal.
class Sealed {
  const Sealed(this.nonce, this.data);

  final Uint8List nonce;
  final Uint8List data;

  Map<String, String> toMap() => {
    'n': base64.encode(nonce),
    'c': base64.encode(data),
  };

  static Sealed? fromMap(Object? value) {
    if (value is! Map) return null;
    final n = value['n'], c = value['c'];
    if (n is! String || c is! String) return null;
    try {
      return Sealed(base64.decode(n), base64.decode(c));
    } on FormatException {
      return null;
    }
  }
}
