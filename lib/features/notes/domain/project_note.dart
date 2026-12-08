import 'dart:convert';

import '../../../core/crypto/note_crypto.dart';
import 'note_lock.dart';

/// Egy projekt jegyzete: cím és formázott tartalom (Quill Delta JSON).
/// Jelszóval zárolható; ilyenkor a tartalom titkosítva van ([sealed]).
class ProjectNote {
  const ProjectNote({
    required this.id,
    required this.projectId,
    required this.title,
    this.content,
    this.preview = '',
    this.sealed,
    this.lock,
    this.createdAt,
    this.updatedAt,
    this.liveRev = 0,
    this.liveEpoch = '',
    this.archived = false,
    this.archivedAt,
    this.createdBy = '',
    this.isPrivate = false,
  });

  /// A jegyzet szerzője.
  final String createdBy;

  /// Privát jegyzet közös projektben (Team csomag): csak a szerzője látja.
  final bool isPrivate;

  final String id;
  final String projectId;
  final String title;

  /// A tartalom Quill Delta JSON-ként (zárolt jegyzetnél null).
  final String? content;

  /// Rövid, egyszerű szöveges előnézet (zárolt jegyzetnél üres).
  final String preview;

  /// A titkosított tartalom (zárolt jegyzetnél).
  final Sealed? sealed;

  /// Jelszavas zár (null: nincs zárolva).
  final NoteLock? lock;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// A közös szerkesztés naplójának utoljára ide mentett sorszáma.
  final int liveRev;

  /// A közös szerkesztés „korszaka”: a valós idejű csatornán kívüli
  /// tartalomváltozás (zárolás, titkosított szerkesztés) újat kezd, így a
  /// régi közös állapot nem írhatja felül.
  final String liveEpoch;

  /// Archivált jegyzet: nem jelenik meg a projekt jegyzetei között, csak
  /// az archívumban, ahonnan visszaállítható vagy véglegesen törölhető.
  final bool archived;
  final DateTime? archivedAt;

  bool get isLocked => lock != null;

  /// A titkosításhoz használt kiegészítő adat.
  String get aad => 'note:$id';
}

/// A Quill Delta JSON egyszerű szövege (előnézethez).
String notePlainText(String? delta) {
  if (delta == null || delta.isEmpty) return '';
  try {
    final ops = jsonDecode(delta);
    if (ops is! List) return '';
    return [
      for (final op in ops)
        if (op is Map && op['insert'] is String) op['insert'] as String,
    ].join();
  } catch (_) {
    return '';
  }
}
