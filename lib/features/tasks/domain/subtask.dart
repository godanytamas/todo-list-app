/// Részfeladat; a fő feladat dokumentumában tároljuk.
class Subtask {
  const Subtask({
    required this.id,
    required this.title,
    this.isDone = false,
    this.completedAt,
  });

  final String id;
  final String title;
  final bool isDone;

  /// Mikor lett kipipálva (a napi célhoz számít).
  final DateTime? completedAt;

  Subtask copyWith({String? title, bool? isDone}) => Subtask(
    id: id,
    title: title ?? this.title,
    isDone: isDone ?? this.isDone,
    completedAt: isDone == null
        ? completedAt
        : (isDone ? (this.isDone ? completedAt : DateTime.now()) : null),
  );
}
