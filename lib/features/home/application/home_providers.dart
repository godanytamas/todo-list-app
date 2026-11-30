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
    this.reminders = const [],
  });

  /// Mai és lejárt feladatok (a sürgősök nélkül, azok a sürgősben vannak).
  final List<TodoTask> today;

  /// A következő 7 nap feladatai (holnaptól).
  final List<TodoTask> upcoming;

  /// Sürgős nyitott feladatok, határidőtől függetlenül.
  final List<TodoTask> urgent;

  /// Emlékeztetők: aminek az emlékeztető ideje elérkezett vagy elmúlt (a
  /// sürgősök nélkül; ezek nem jelennek meg a mai feladatok között).
  final List<TodoTask> reminders;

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
    final reminders = <TodoTask>[];
    for (final t in open) {
      final remindAt = t.remindAt;
      final reminded = remindAt != null && !remindAt.isAfter(now);
      if (reminded && !t.isUrgent) reminders.add(t);
      final due = t.dueDate;
      if (due != null) {
        if (reminded) {
          // Az emlékeztetők szekcióban (vagy a sürgősben) látszik.
        } else if (!due.isAfter(endToday)) {
          // A sürgős mai feladat csak a sürgősök között látszik.
          if (!t.isUrgent) today.add(t);
        } else if (!due.isAfter(endUpcoming)) {
          upcoming.add(t);
        }
      }
      if (t.isUrgent) urgent.add(t);
      // A gyors listában csak az, ami a sürgős, emlékeztető vagy mai
      // szekcióban még nem szerepel.
      final shownAbove =
          t.isUrgent ||
          (reminders.isNotEmpty && identical(reminders.last, t)) ||
          (today.isNotEmpty && identical(today.last, t));
      if (t.isQuick && !shownAbove) quick.add(t);
    }
    today.sort(TaskSorting.byDue);
    upcoming.sort(TaskSorting.byDue);
    urgent.sort(TaskSorting.byDue);
    quick.sort(TaskSorting.compareIgnoringDone);
    reminders.sort(TaskSorting.byDue);
    return HomeSections(
      today: today,
      upcoming: upcoming,
      urgent: urgent,
      quick: quick,
      reminders: reminders,
    );
  }
}

final homeSectionsProvider = Provider<AsyncValue<HomeSections>>((ref) {
  return ref
      .watch(openTasksProvider)
      .whenData((open) => HomeSections.build(open, DateTime.now()));
});
