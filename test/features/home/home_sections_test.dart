import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/home/application/home_providers.dart';
import 'package:alpha_todo/features/tasks/domain/priority.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';

TodoTask _t(String id, {DateTime? due, Priority p = Priority.none}) => TodoTask(
      id: id,
      projectId: 'p',
      listId: 'l',
      title: id,
      dueDate: due,
      priority: p,
    );

void main() {
  final now = DateTime(2026, 11, 27, 12);

  test('mai, közelgő és kritikus feladatok szétválogatása', () {
    final s = HomeSections.build([
      _t('overdue', due: DateTime(2026, 11, 20)),
      _t('today', due: DateTime(2026, 11, 27, 18)),
      _t('tomorrow', due: DateTime(2026, 11, 28)),
      _t('in7', due: DateTime(2026, 12, 4, 20)),
      _t('in8', due: DateTime(2026, 12, 5)),
      _t('nodate'),
      _t('crit', p: Priority.critical),
    ], now);

    expect(s.today.map((t) => t.id), ['overdue', 'today']);
    expect(s.upcoming.map((t) => t.id), ['tomorrow', 'in7']);
    expect(s.critical.map((t) => t.id), ['crit']);
  });

  test('kritikus feladat a mai nézetben is megjelenik, ha mára esik', () {
    final s = HomeSections.build([
      _t('c', due: DateTime(2026, 11, 27), p: Priority.critical),
    ], now);
    expect(s.today, hasLength(1));
    expect(s.critical, hasLength(1));
  });
}
