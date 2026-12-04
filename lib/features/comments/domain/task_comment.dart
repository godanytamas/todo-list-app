/// Megjegyzés egy feladaton (`tasks/{taskId}/comments/{id}`).
class TaskComment {
  const TaskComment({
    required this.id,
    required this.authorId,
    required this.text,
    this.content,
    this.mentions = const [],
    this.pinned = false,
    this.parentId,
    this.createdAt,
  });

  final String id;
  final String authorId;

  /// Egyszerű szöveg (értesítéshez, kereséshez).
  final String text;

  /// Formázott tartalom Quill Delta JSON-ként; régi megjegyzésnél null.
  final String? content;

  /// Az említett tagok azonosítói (ők értesítést kapnak).
  final List<String> mentions;
  final DateTime? createdAt;

  /// Kitűzve: mindig felül, kiemelve.
  final bool pinned;

  /// Válasznál a megjegyzés azonosítója, amelyre válaszol (egy szint: a
  /// válaszra adott válasz is az eredeti megjegyzéshez tartozik).
  final String? parentId;

  bool get isReply => parentId != null;
}
