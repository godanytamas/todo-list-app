import 'package:alpha_todo/features/tasks/domain/reminder.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('emlékeztető: N perccel a határidő előtt', () {
    final due = DateTime(2026, 12, 1, 14, 30);
    expect(
      const Reminder(15).remindAt(due, hasTime: true),
      DateTime(2026, 12, 1, 14, 15),
    );
    // Időpont nélkül a nap 9:00 a viszonyítási pont.
    expect(
      const Reminder(24 * 60).remindAt(due, hasTime: false),
      DateTime(2026, 11, 30, 9),
    );
  });

  test('elvégzett vagy határidő nélküli feladatnak nincs értesítése', () {
    final t = TodoTask(
      id: 'x',
      projectId: '',
      listId: '',
      title: 'a',
      dueDate: DateTime(2026, 12, 1, 10),
      hasDueTime: true,
      reminder: const Reminder(0),
    );
    expect(t.remindAt, DateTime(2026, 12, 1, 10));
    expect(t.copyWith(isDone: true).remindAt, isNull);
    expect(t.copyWith(dueDate: () => null).remindAt, isNull);
    expect(Reminder.fromMap({'minutesBefore': 30}), const Reminder(30));
    expect(Reminder.fromMap(null), isNull);
  });
}
