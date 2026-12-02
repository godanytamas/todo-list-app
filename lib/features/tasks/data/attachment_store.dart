import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// A csatolt fájlok tárolása (Firebase Storage). Absztrakt, hogy a
/// tesztekben helyettesíthető legyen.
abstract class AttachmentStore {
  /// Feltöltés a megadott helyre.
  Future<void> upload(String path, Uint8List data, {String? contentType});

  /// Letöltési link (a fájl megnyitásához).
  Future<String> downloadUrl(String path);

  Future<void> delete(String path);
}

class FirebaseAttachmentStore implements AttachmentStore {
  FirebaseStorage get _storage => FirebaseStorage.instance;

  @override
  Future<void> upload(
    String path,
    Uint8List data, {
    String? contentType,
  }) async {
    await _storage
        .ref(path)
        .putData(data, SettableMetadata(contentType: contentType));
  }

  @override
  Future<String> downloadUrl(String path) =>
      _storage.ref(path).getDownloadURL();

  @override
  Future<void> delete(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      // Ami már nincs meg, azt nem kell törölni.
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
