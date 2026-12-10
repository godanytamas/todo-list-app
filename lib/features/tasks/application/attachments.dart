import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/attachment_store.dart';
import '../domain/task_attachment.dart';

final attachmentStoreProvider = Provider<AttachmentStore>(
  (ref) => FirebaseAttachmentStore(),
);

/// A fájl nagyobb, mint amit a csomag megenged.
class AttachmentTooLarge implements Exception {
  const AttachmentTooLarge(this.name);
  final String name;
}

/// A szerver elutasította a feltöltést (nincs fizetős csomag, vagy megtelt
/// a projekt tulajdonosának tárhelye).
class AttachmentNotAllowed implements Exception {
  const AttachmentNotAllowed(this.name);
  final String name;
}

/// Csatolmányok feltöltése és törlése.
class AttachmentActions {
  AttachmentActions(this._ref);

  final Ref _ref;
  var _counter = 0;

  AttachmentStore get _store => _ref.read(attachmentStoreProvider);

  /// Feltöltés a feladathoz; [maxBytes]-nál nagyobb fájlnál
  /// [AttachmentTooLarge]. A fájl a [billTo] felhasználó (a projekt
  /// tulajdonosa, gyors listán én) tárhelykvótájába számít.
  ///
  /// [folder]: `tasks` (feladat csatolmánya) vagy `releases` (release
  /// dokumentuma); a [taskId] ekkor a release azonosítója.
  Future<TaskAttachment> upload({
    required String taskId,
    String folder = 'tasks',
    required String name,
    required Uint8List bytes,
    required String billTo,
    required int maxBytes,
  }) async {
    if (bytes.length > maxBytes) throw AttachmentTooLarge(name);
    final uid = _ref.read(currentUidProvider);
    if (uid == null) throw StateError('signed-out');
    final id =
        '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        '${(_counter++).toRadixString(36)}';
    final safe = name.replaceAll(RegExp(r'[/\\#?\[\]*]'), '_');
    final path = 'users/$uid/$folder/$taskId/$id-$safe';
    final type = contentTypeOf(name);
    try {
      await _store.upload(
        path,
        bytes,
        contentType: type,
        metadata: {'billTo': billTo},
      );
    } on FirebaseException catch (e) {
      if (e.code == 'unauthorized') throw AttachmentNotAllowed(name);
      rethrow;
    }
    return TaskAttachment(
      id: id,
      name: name,
      size: bytes.length,
      path: path,
      contentType: type,
    );
  }

  Future<String> downloadUrl(TaskAttachment a) => _store.downloadUrl(a.path);

  /// Törlés a tárhelyről (a hibát elnyeli: legfeljebb árva fájl marad).
  void deleteAll(Iterable<TaskAttachment> attachments) {
    for (final a in attachments) {
      unawaited(_store.delete(a.path).catchError((Object _) {}));
    }
  }
}

final attachmentActionsProvider = Provider<AttachmentActions>(
  AttachmentActions.new,
);

/// A fájl típusa a kiterjesztés alapján (a böngészőben megnyitáshoz).
String? contentTypeOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0) return null;
  return const {
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'heic': 'image/heic',
    'svg': 'image/svg+xml',
    'pdf': 'application/pdf',
    'txt': 'text/plain',
    'md': 'text/markdown',
    'csv': 'text/csv',
    'json': 'application/json',
    'zip': 'application/zip',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    'mp3': 'audio/mpeg',
  }[name.substring(dot + 1).toLowerCase()];
}
