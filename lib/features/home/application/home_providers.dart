import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../tasks/application/task_sorting.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/todo_task.dart';

/// Az összesítő szegmensei.
class HomeSections {
  const HomeSections({
    required this.today,
    required this.upcoming,
    required this.urgent,
    required this.quick,
  });

  /// Mai és lejárt feladatok (a sürgősök nélkül, azok a sürgősben vannak).
  final List<TodoTask> today;

  /// A következő 7 nap feladatai (holnaptól).
  final List<TodoTask> upcoming;

  /// Sürgős nyitott feladatok, határidőtől függetlenül.
  final List<TodoTask> urgent;

  /// Projekt nélküli feladatok (gyors lista).
  final List<TodoTask> quick;

  static const upcomingDays = 7;

  static HomeSections build(List<TodoTask> open, DateTime now) {
    final endToday = AppDates.endOfDay(now);
    final endUpcoming = AppDates.endOfDay(
      now.add(const Duration(days: upcomingDays)),
    );

    final today = <TodoTask>[];
    final upcoming = <TodoTask>[];
    final urgent = <TodoTask>[];
    final quick = <TodoTask>[];
    for (final t in open) {
      if (t.isQuick) quick.add(t);
      final due = t.dueDate;
      if (due != null) {
        if (!due.isAfter(endToday)) {
          // A sürgős mai feladat csak a sürgősök között látszik.
          if (!t.isUrgent) today.add(t);
        } else if (!due.isAfter(endUpcoming)) {
          upcoming.add(t);
        }
      }
      if (t.isUrgent) urgent.add(t);
    }
    today.sort(TaskSorting.byDue);
    upcoming.sort(TaskSorting.byDue);
    urgent.sort(TaskSorting.byDue);
    quick.sort(TaskSorting.compareIgnoringDone);
    return HomeSections(
      today: today,
      upcoming: upcoming,
      urgent: urgent,
      quick: quick,
    );
  }
}

final homeSectionsProvider = Provider<AsyncValue<HomeSections>>((ref) {
  return ref
      .watch(openTasksProvider)
      .whenData((open) => HomeSections.build(open, DateTime.now()));
});
