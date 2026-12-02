import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_utils.dart';
import '../../tasks/application/task_sorting.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/todo_task.dart';

/// Az összesítő szegmensei: sürgős, mai, majd projektenként a nyitott
/// feladatok (és a projekt nélküli gyors lista).
class HomeSections {
  const HomeSections({
    required this.today,
    required this.urgent,
    required this.quick,
    this.byProject = const {},
  });

  /// Mai és lejárt feladatok (a sürgősök nélkül, azok a sürgősben vannak).
  final List<TodoTask> today;

  /// Sürgős nyitott feladatok, határidőtől függetlenül.
  final List<TodoTask> urgent;

  /// Projektenként a nyitott feladatok, amik fent még nem szerepelnek.
  final Map<String, List<TodoTask>> byProject;

  /// Projekt nélküli feladatok (gyors lista), amik fent még nem szerepelnek.
  final List<TodoTask> quick;

  static HomeSections build(List<TodoTask> open, DateTime now) {
    final endToday = AppDates.endOfDay(now);
    final today = <TodoTask>[];
    final urgent = <TodoTask>[];
    final quick = <TodoTask>[];
    final byProject = <String, List<TodoTask>>{};
    for (final t in open) {
      final due = t.dueDate;
      if (t.isUrgent) {
        urgent.add(t);
      } else if (due != null && !due.isAfter(endToday)) {
        today.add(t);
      } else if (t.isQuick) {
        quick.add(t);
      } else {
        (byProject[t.projectId] ??= []).add(t);
      }
    }
    today.sort(TaskSorting.byDue);
    urgent.sort(TaskSorting.byDue);
    quick.sort(TaskSorting.compareIgnoringDone);
    for (final l in byProject.values) {
      l.sort(TaskSorting.compareIgnoringDone);
    }
    return HomeSections(
      today: today,
      urgent: urgent,
      quick: quick,
      byProject: byProject,
    );
  }
}

final homeSectionsProvider = Provider<AsyncValue<HomeSections>>((ref) {
  return ref
      .watch(openTasksProvider)
      .whenData((open) => HomeSections.build(open, DateTime.now()));
});
