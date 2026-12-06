import 'package:alpha_todo/features/timetracking/domain/time_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('napi bontás projektenként', () {
    TaskTimeEntry e(int day, String project, int minutes) => (
      entry: TimeEntry(
        id: '$day-$project-$minutes',
        uid: 'u1',
        minutes: minutes,
        day: DateTime(2026, 12, day),
        createdAt: day,
      ),
      taskId: 't-$project',
      taskTitle: 'Feladat',
      projectId: project,
    );
    final r = MonthlyTimeReport.build([
      e(3, 'piros', 60),
      e(3, 'zold', 30),
      e(3, 'piros', 30),
      e(5, 'zold', 45),
    ], DateTime(2026, 12));
    final days = r.byDayAndProject;
    expect(days, hasLength(31));
    expect(days[2], {'piros': 90, 'zold': 30});
    expect(days[4], {'zold': 45});
    expect(days[0], isEmpty);
  });
}
