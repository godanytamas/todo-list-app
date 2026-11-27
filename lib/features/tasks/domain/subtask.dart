/// Részfeladat; a fő feladat dokumentumában tároljuk.
class Subtask {
  const Subtask({required this.id, required this.title, this.isDone = false});

  final String id;
  final String title;
  final bool isDone;

  Subtask copyWith({String? title, bool? isDone}) => Subtask(
        id: id,
        title: title ?? this.title,
        isDone: isDone ?? this.isDone,
      );
}
