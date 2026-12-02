/// Egy feladathoz csatolt fájl. Maga a fájl a Firebase Storage-ban van
/// ([path]), a feladat dokumentuma csak az adatait tárolja.
class TaskAttachment {
  const TaskAttachment({
    required this.id,
    required this.name,
    required this.size,
    required this.path,
    this.contentType,
  });

  /// Egy fájl legfeljebb ekkora lehet (5 MB).
  static const maxBytes = 5 * 1024 * 1024;

  /// Egy feladathoz legfeljebb ennyi fájl csatolható.
  static const maxPerTask = 10;

  final String id;
  final String name;

  /// Méret bájtban.
  final int size;

  /// Helye a Storage-ban (`users/{uid}/tasks/{taskId}/{id}-{name}`).
  final String path;
  final String? contentType;

  bool get isImage => contentType?.startsWith('image/') ?? false;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'size': size,
    'path': path,
    'contentType': contentType,
  };

  static TaskAttachment? fromMap(Object? m) {
    if (m is! Map) return null;
    final id = m['id'], name = m['name'], path = m['path'];
    if (id is! String || name is! String || path is! String) return null;
    final size = m['size'];
    return TaskAttachment(
      id: id,
      name: name,
      size: size is num ? size.toInt() : 0,
      path: path,
      contentType: m['contentType'] as String?,
    );
  }

  static List<TaskAttachment> listFrom(Object? value) => [
    if (value is List)
      for (final m in value) ?TaskAttachment.fromMap(m),
  ];
}

/// Olvasható fájlméret: „512 B”, „34 KB”, „1,2 MB”.
String formatFileSize(int bytes, {String decimal = ','}) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
  return '${mb.replaceAll('.', decimal)} MB';
}
