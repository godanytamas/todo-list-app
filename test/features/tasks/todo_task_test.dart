import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/tasks/application/task_sorting.dart';
import 'package:alpha_todo/features/tasks/domain/priority.dart';
import 'package:alpha_todo/features/tasks/domain/subtask.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';

void main() {
  group('részfeladat készültség', () {
    test('nincs részfeladat → null', () {
      const t = TodoTask(id: '1', projectId: 'p', listId: 'l', title: 'x');
      expect(t.subtaskProgress, isNull);
    });

    test('2/4 kész → 50%', () {
      const t = TodoTask(
        id: '1',
        projectId: 'p',
        listId: 'l',
        title: 'x',
        subtasks: [
          Subtask(id: 'a', title: 'a', isDone: true),
          Subtask(id: 'b', title: 'b', isDone: true),
          Subtask(id: 'c', title: 'c'),
          Subtask(id: 'd', title: 'd'),
        ],
      );
      expect(t.completedSubtasks, 2);
      expect(t.subtaskProgress, 0.5);
    });
  });

  test('lejárt: dátum nélküli időpont csak másnaptól lejárt', () {
    final now = DateTime(2026, 11, 27, 15);
    TodoTask t(DateTime d, {bool time = false}) => TodoTask(
          id: '1',
          projectId: 'p',
          listId: 'l',
          title: 'x',
          dueDate: d,
          hasDueTime: time,
        );
    expect(t(DateTime(2026, 11, 27)).isOverdue(now), isFalse);
    expect(t(DateTime(2026, 11, 26)).isOverdue(now), isTrue);
    expect(t(DateTime(2026, 11, 27, 14), time: true).isOverdue(now), isTrue);
    expect(t(DateTime(2026, 11, 27, 16), time: true).isOverdue(now), isFalse);
  });

  test('rendezés: nyitott elöl, prioritás, majd határidő', () {
    TodoTask t(String id, Priority p, {bool done = false, DateTime? due}) =>
        TodoTask(
          id: id,
          projectId: 'p',
          listId: 'l',
          title: id,
          priority: p,
          isDone: done,
          dueDate: due,
        );
    final sorted = TaskSorting.sorted([
      t('done', Priority.critical, done: true),
      t('low', Priority.low),
      t('highLate', Priority.high, due: DateTime(2026, 12, 2)),
      t('highEarly', Priority.high, due: DateTime(2026, 12, 1)),
    ]);
    expect(sorted.map((e) => e.id), ['highEarly', 'highLate', 'low', 'done']);
  });

  test('prioritás visszaolvasása névből', () {
    expect(Priority.fromName('critical'), Priority.critical);
    expect(Priority.fromName('ismeretlen'), Priority.none);
  });
}
