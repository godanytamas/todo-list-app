import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../projects/application/folder_lock_providers.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../data/tags_repository.dart';
import '../data/tasks_repository.dart';
import '../domain/tag.dart';
import '../domain/todo_task.dart';
import 'task_sorting.dart';

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(
    ref.watch(userStoreProvider),
    keys: ref.watch(folderKeysProvider),
    encryptedLists: ref.watch(encryptedListIdsProvider),
  ),
);

final tagsRepositoryProvider = Provider<TagsRepository>(
  (ref) => TagsRepository(ref.watch(userStoreProvider)),
);

/// Egy lista feladatai, rendezve (nyitottak elöl, prioritás és határidő
/// szerint).
final listTasksProvider = StreamProvider.family<List<TodoTask>, String>(
  (ref, listId) => ref
      .watch(tasksRepositoryProvider)
      .watchByList(listId)
      .map(TaskSorting.sorted),
);

/// Egy projekt közvetlen (mappán kívüli) feladatai, rendezve.
final projectDirectTasksProvider =
    StreamProvider.family<List<TodoTask>, String>(
      (ref, projectId) => ref
          .watch(tasksRepositoryProvider)
          .watchDirectInProject(projectId)
          .map(TaskSorting.sorted),
    );

/// A projekt nélküli (gyors listás) feladatok.
/// Egy feladat azonosító szerint (a `/task/:id` mélylinkhez).
final taskByIdProvider = StreamProvider.family<TodoTask?, String>(
  (ref, id) => ref.watch(tasksRepositoryProvider).watchOne(id),
);

final quickTasksProvider = StreamProvider<List<TodoTask>>(
  (ref) =>
      ref.watch(tasksRepositoryProvider).watchQuick().map(TaskSorting.sorted),
);

/// Minden nyitott feladat, az archivált projektek és a zárolt mappák
/// feladatai nélkül.
final openTasksProvider = Provider<AsyncValue<List<TodoTask>>>((ref) {
  final tasks = ref.watch(_rawOpenTasksProvider);
  final projects = ref.watch(projectsByIdProvider);
  final locked = ref.watch(lockedListIdsProvider);
  final archived = ref.watch(archivedListIdsProvider);
  return tasks.whenData(
    (list) => list
        .where((t) => projects[t.projectId]?.archived != true)
        .where((t) => !locked.contains(t.listId))
        .where((t) => !archived.contains(t.listId))
        .toList(growable: false),
  );
});

final _rawOpenTasksProvider = StreamProvider<List<TodoTask>>(
  (ref) => ref.watch(tasksRepositoryProvider).watchOpen(),
);

/// Nyitott feladatok száma listánként és projektenként.
final openCountsProvider =
    Provider<({Map<String, int> byList, Map<String, int> byProject})>((ref) {
      final tasks = ref.watch(_rawOpenTasksProvider).value ?? const [];
      final byList = <String, int>{};
      final byProject = <String, int>{};
      for (final t in tasks) {
        if (t.projectId.isEmpty) continue; // gyors lista
        if (t.listId.isNotEmpty) {
          byList.update(t.listId, (v) => v + 1, ifAbsent: () => 1);
        }
        byProject.update(t.projectId, (v) => v + 1, ifAbsent: () => 1);
      }
      return (byList: byList, byProject: byProject);
    });

/// Az elmentett címkék (a címkeválasztó javaslataihoz).
final tagsProvider = StreamProvider<List<Tag>>(
  (ref) => ref.watch(tagsRepositoryProvider).watchAll(),
);
