import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../activity/application/activity_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../sync/application/sync_conflicts.dart';
import '../data/tags_repository.dart';
import '../data/tasks_repository.dart';
import '../domain/tag.dart';
import '../domain/todo_task.dart';
import 'task_sorting.dart';

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(
    ref.watch(userStoreProvider),
    // Mindig a legfrissebb taglistát olvassa (a feladat `access` mezője).
    members: (projectId) => ref.read(projectProvider(projectId))?.members,
    activity: ref.watch(activityRepositoryProvider),
    sync: ref.watch(syncWriterProvider),
  ),
);

final tagsRepositoryProvider = Provider<TagsRepository>(
  (ref) => TagsRepository(ref.watch(userStoreProvider)),
);

/// Egy projekt feladatai, rendezve.
final projectTasksProvider = StreamProvider.family<List<TodoTask>, String>(
  (ref, projectId) => ref
      .watch(tasksRepositoryProvider)
      .watchByProject(projectId)
      .map(TaskSorting.sorted),
);

/// Egy feladat azonosító szerint (a `/task/:id` mélylinkhez).
final taskByIdProvider = StreamProvider.family<TodoTask?, String>(
  (ref, id) => ref.watch(tasksRepositoryProvider).watchOne(id),
);

/// A projekt nélküli (gyors listás) feladatok.
final quickTasksProvider = StreamProvider<List<TodoTask>>(
  (ref) =>
      ref.watch(tasksRepositoryProvider).watchQuick().map(TaskSorting.sorted),
);

/// Minden nyitott feladat, az archivált projektek feladatai nélkül.
final openTasksProvider = Provider<AsyncValue<List<TodoTask>>>((ref) {
  final tasks = ref.watch(_rawOpenTasksProvider);
  final projects = ref.watch(projectsByIdProvider);
  return tasks.whenData(
    (list) => list
        .where((t) => projects[t.projectId]?.archived != true)
        .toList(growable: false),
  );
});

final _rawOpenTasksProvider = StreamProvider<List<TodoTask>>(
  (ref) => ref.watch(tasksRepositoryProvider).watchOpen(),
);

/// Nyitott feladatok száma projektenként.
final openCountsProvider = Provider<Map<String, int>>((ref) {
  final tasks = ref.watch(_rawOpenTasksProvider).value ?? const [];
  final byProject = <String, int>{};
  for (final t in tasks) {
    if (t.projectId.isEmpty) continue; // gyors lista
    byProject.update(t.projectId, (v) => v + 1, ifAbsent: () => 1);
  }
  return byProject;
});

/// Az elmentett címkék (a címkeválasztó javaslataihoz).
final tagsProvider = StreamProvider<List<Tag>>(
  (ref) => ref.watch(tagsRepositoryProvider).watchAll(),
);
