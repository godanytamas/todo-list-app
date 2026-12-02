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
  });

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
