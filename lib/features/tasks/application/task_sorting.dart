import '../domain/todo_task.dart';

abstract final class TaskSorting {
  /// Nyitottak elöl; azon belül magasabb prioritás, majd korábbi határidő.
  static List<TodoTask> sorted(List<TodoTask> tasks) =>
      [...tasks]..sort(compare);

  static int compare(TodoTask a, TodoTask b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
    return compareIgnoringDone(a, b);
  }

  /// Mint [compare], de a kész állapotot figyelmen kívül hagyja (így egy
  /// éppen kipipált feladat a helyén marad).
  static int compareIgnoringDone(TodoTask a, TodoTask b) {
    final p = b.priority.index.compareTo(a.priority.index);
    if (p != 0) return p;
    final ad = a.dueDate, bd = b.dueDate;
    if (ad != null && bd != null) {
      final d = ad.compareTo(bd);
      if (d != 0) return d;
    } else if (ad != null || bd != null) {
      return ad != null ? -1 : 1;
    }
    final ac = a.createdAt, bc = b.createdAt;
    if (ac != null && bc != null) return ac.compareTo(bc);
    return a.title.compareTo(b.title);
  }

  /// Határidő szerint, azon belül prioritás szerint.
  static int byDue(TodoTask a, TodoTask b) {
    final ad = a.dueDate, bd = b.dueDate;
    if (ad != null && bd != null) {
      final d = ad.compareTo(bd);
      if (d != 0) return d;
    } else if (ad != null || bd != null) {
      return ad != null ? -1 : 1;
    }
    return b.priority.index.compareTo(a.priority.index);
  }
}
