import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/home/application/home_providers.dart';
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

  test('sürgős feladat a mai nézetben is megjelenik, ha mára esik', () {
    final s = HomeSections.build([
      _t('c', due: DateTime(2026, 11, 27), urgent: true),
    ], now);
    expect(s.today, hasLength(1));
    expect(s.urgent, hasLength(1));
  });
}
