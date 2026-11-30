import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/home/application/home_providers.dart';
import 'package:alpha_todo/features/tasks/domain/reminder.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';

TodoTask _t(String id, {DateTime? due, bool urgent = false}) => TodoTask(
  id: id,
  projectId: 'p',
  listId: 'l',
  title: id,
  dueDate: due,
  isUrgent: urgent,
);

void main() {
  final now = DateTime(2026, 11, 27, 12);

  test('mai, közelgő és sürgős feladatok szétválogatása', () {
    final s = HomeSections.build([
      _t('overdue', due: DateTime(2026, 11, 20)),
      _t('today', due: DateTime(2026, 11, 27, 18)),
      _t('tomorrow', due: DateTime(2026, 11, 28)),
      _t('in7', due: DateTime(2026, 12, 4, 20)),
      _t('in8', due: DateTime(2026, 12, 5)),
      _t('nodate'),
      _t('crit', urgent: true),
    ], now);

    expect(s.today.map((t) => t.id), ['overdue', 'today']);
    expect(s.upcoming.map((t) => t.id), ['tomorrow', 'in7']);
    expect(s.urgent.map((t) => t.id), ['crit']);
  });

  test('mára eső sürgős feladat csak a sürgősben látszik', () {
    final s = HomeSections.build([
      _t('c', due: DateTime(2026, 11, 27), urgent: true),
    ], now);
    expect(s.today, isEmpty);
    expect(s.urgent, hasLength(1));
  });

  test('elérkezett és lejárt emlékeztetők külön szekcióban', () {
    TodoTask r(String id, DateTime due, {bool urgent = false}) => TodoTask(
      id: id,
      projectId: 'p',
      listId: 'l',
      title: id,
      dueDate: due,
      hasDueTime: true,
      isUrgent: urgent,
      reminder: const Reminder(30),
    );
    final s = HomeSections.build([
      r('fired', DateTime(2026, 11, 27, 12, 15)),
      r('past', DateTime(2026, 11, 25, 9)),
      r('later', DateTime(2026, 11, 27, 18)),
      r('urgent', DateTime(2026, 11, 27, 12, 10), urgent: true),
    ], now);
    expect(s.reminders.map((t) => t.id), ['past', 'fired']);
    expect(s.today.map((t) => t.id), ['later']);
    expect(s.urgent.map((t) => t.id), ['urgent']);
  });

  test('a gyors listában nem ismétlődik, ami fent már látszik', () {
    TodoTask q(
      String id, {
      DateTime? due,
      bool urgent = false,
      bool r = false,
    }) => TodoTask(
      id: id,
      projectId: '',
      listId: '',
      title: id,
      dueDate: due,
      hasDueTime: due != null,
      isUrgent: urgent,
      reminder: r ? const Reminder(30) : null,
    );
    final s = HomeSections.build([
      q('plain'),
      q('urgent', urgent: true),
      q('today', due: DateTime(2026, 11, 27, 18)),
      q('reminded', due: DateTime(2026, 11, 27, 12, 15), r: true),
      q('tomorrow', due: DateTime(2026, 11, 28, 10)),
    ], now);
    expect(s.quick.map((t) => t.id).toSet(), {'plain', 'tomorrow'});
  });
}
