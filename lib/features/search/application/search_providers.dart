import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../projects/application/folder_lock_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../tasks/application/task_sorting.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/todo_task.dart';
import 'task_search.dart';

/// Minden feladat szűrés nélkül (archivált és zárolt is).
final rawAllTasksProvider = StreamProvider<List<TodoTask>>(
  (ref) => ref.watch(tasksRepositoryProvider).watchAll(),
);

/// Minden feladat (nyitott és elvégzett), az archivált projektek és a
/// zárolt mappák nélkül.
final allTasksProvider = Provider<AsyncValue<List<TodoTask>>>((ref) {
  final projects = ref.watch(projectsByIdProvider);
  final locked = ref.watch(lockedListIdsProvider);
  final archived = ref.watch(archivedListIdsProvider);
  return ref
      .watch(rawAllTasksProvider)
      .whenData(
        (list) => TaskSorting.sorted(
          list
              .where((t) => projects[t.projectId]?.archived != true)
              .where((t) => !locked.contains(t.listId))
              .where((t) => !archived.contains(t.listId))
              .toList(),
        ),
      );
});

/// A használt címkék gyakoriság szerint (címkefelhőhöz, címkék oldalhoz).
final tagUsageProvider = Provider<List<({String tag, int count})>>(
  (ref) => TaskSearch.tagUsage(ref.watch(allTasksProvider).value ?? const []),
);
