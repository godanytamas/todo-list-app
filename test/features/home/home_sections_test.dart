import 'package:flutter_test/flutter_test.dart';
import 'package:alpha_todo/features/home/application/home_providers.dart';
import 'package:alpha_todo/features/tasks/domain/reminder.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';

TodoTask _t(
  String id, {
  String projectId = 'p',
  DateTime? due,
  bool urgent = false,
}) => TodoTask(
  id: id,
  projectId: projectId,
  title: id,
  dueDate: due,
  hasDueTime: due != null,
  isUrgent: urgent,
);

void main() {
  final now = DateTime(2026, 11, 27, 12);

  test('sürgős, mai, majd projektenként a többi nyitott feladat', () {
    final s = HomeSections.build([
      _t('overdue', due: DateTime(2026, 11, 20)),
      _t('today', due: DateTime(2026, 11, 27, 18)),
      _t('tomorrow', due: DateTime(2026, 11, 28)),
      _t('nodate'),
      _t('other', projectId: 'q'),
      _t('crit', urgent: true),
      _t('quick', projectId: ''),
    ], now);

    expect(s.urgent.map((t) => t.id), ['crit']);
    expect(s.today.map((t) => t.id), ['overdue', 'today']);
    expect(s.byProject['p']!.map((t) => t.id).toSet(), {'tomorrow', 'nodate'});
    expect(s.byProject['q']!.map((t) => t.id), ['other']);
    expect(s.quick.map((t) => t.id), ['quick']);
  });

  test('mára eső sürgős feladat csak a sürgősben látszik', () {
    final s = HomeSections.build([
      _t('c', due: DateTime(2026, 11, 27), urgent: true),
    ], now);
    expect(s.today, isEmpty);
    expect(s.urgent, hasLength(1));
    expect(s.byProject, isEmpty);
  });

  test('a mai feladat emlékeztetővel is a maiak között van', () {
    final s = HomeSections.build([
      TodoTask(
        id: 'fired',
        projectId: 'p',
        title: 'fired',
        dueDate: DateTime(2026, 11, 27, 12, 15),
        hasDueTime: true,
        reminder: const Reminder(30),
      ),
    ], now);
    expect(s.today.map((t) => t.id), ['fired']);
    expect(s.byProject, isEmpty);
  });
}
