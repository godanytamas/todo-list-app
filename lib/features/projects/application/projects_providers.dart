import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/lists_repository.dart';
import '../data/projects_repository.dart';
import '../domain/project.dart';
import '../domain/project_list.dart';

final projectsRepositoryProvider = Provider<ProjectsRepository>(
  (ref) => ProjectsRepository(ref.watch(userStoreProvider)),
);

final listsRepositoryProvider = Provider<ListsRepository>(
  (ref) => ListsRepository(ref.watch(userStoreProvider)),
);

/// Minden projekt (archiváltak is), létrehozás szerinti sorrendben.
final projectsProvider = StreamProvider<List<Project>>(
  (ref) => ref.watch(projectsRepositoryProvider).watchAll(),
);

/// Projektek azonosító szerint (gyors kereséshez).
final projectsByIdProvider = Provider<Map<String, Project>>((ref) {
  final projects = ref.watch(projectsProvider).value ?? const [];
  return {for (final p in projects) p.id: p};
});

final projectProvider = Provider.family<Project?, String>(
  (ref, id) => ref.watch(projectsByIdProvider)[id],
);

/// Egy projekt listái.
final projectListsProvider = StreamProvider.family<List<ProjectList>, String>(
  (ref, projectId) =>
      ref.watch(listsRepositoryProvider).watchByProject(projectId),
);

/// Minden lista azonosító szerint (a nyitólap kontextus-címkéihez).
final allListsByIdProvider = StreamProvider<Map<String, ProjectList>>(
  (ref) => ref
      .watch(listsRepositoryProvider)
      .watchAll()
      .map((lists) => {for (final l in lists) l.id: l}),
);
