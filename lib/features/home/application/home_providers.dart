import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../tasks/application/task_sorting.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/priority.dart';
import '../../tasks/domain/todo_task.dart';

/// A nyitólap három nézete.
class HomeSections {
  const HomeSections({
    required this.today,
    required this.upcoming,
    required this.critical,
  });

  /// Mai és lejárt feladatok.
  final List<TodoTask> today;

  /// A következő 7 nap feladatai (holnaptól).
  final List<TodoTask> upcoming;

  /// Kritikus prioritású nyitott feladatok, határidőtől függetlenül.
  final List<TodoTask> critical;

  static const upcomingDays = 7;

  static HomeSections build(List<TodoTask> open, DateTime now) {
    final endToday = AppDates.endOfDay(now);
    final endUpcoming = AppDates.endOfDay(
      now.add(const Duration(days: upcomingDays)),
    );

    final today = <TodoTask>[];
    final upcoming = <TodoTask>[];
    final critical = <TodoTask>[];
    for (final t in open) {
      final due = t.dueDate;
      if (due != null) {
        if (!due.isAfter(endToday)) {
          today.add(t);
        } else if (!due.isAfter(endUpcoming)) {
          upcoming.add(t);
        }
      }
      if (t.priority == Priority.critical) critical.add(t);
    }
    today.sort(TaskSorting.byDue);
    upcoming.sort(TaskSorting.byDue);
    critical.sort(TaskSorting.byDue);
    return HomeSections(today: today, upcoming: upcoming, critical: critical);
  }
}

final homeSectionsProvider = Provider<AsyncValue<HomeSections>>((ref) {
  return ref
      .watch(openTasksProvider)
      .whenData((open) => HomeSections.build(open, DateTime.now()));
});
