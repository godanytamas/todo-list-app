import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../search/application/search_providers.dart';
import 'projects_providers.dart';

/// Egy projekt összesítője a projektlistához.
class ProjectStats {
  const ProjectStats({
    this.folders = 0,
    this.tasks = 0,
    this.openTasks = 0,
    this.updatedAt,
  });

  /// A nem archivált mappák száma.
  final int folders;

  /// Az összes feladat (archivált mappák nélkül).
  final int tasks;
  final int openTasks;

  /// A projekt, a mappái vagy a feladatai közül a legutóbbi módosítás.
  final DateTime? updatedAt;
}

DateTime? _latest(DateTime? a, DateTime? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.isAfter(b) ? a : b;
}

/// Projektenkénti összesítő: mappák, feladatok, utolsó módosítás.
final projectStatsProvider = Provider<Map<String, ProjectStats>>((ref) {
  final projects = ref.watch(projectsProvider).value ?? const [];
  final lists = ref.watch(allListsByIdProvider).value ?? const {};
  final tasks = ref.watch(rawAllTasksProvider).value ?? const [];

  final folders = <String, int>{};
  final tasksCount = <String, int>{};
  final open = <String, int>{};
  final updated = <String, DateTime?>{
    for (final p in projects) p.id: _latest(p.updatedAt, p.createdAt),
  };
  final archivedLists = <String>{};
  for (final l in lists.values) {
    if (l.archived) {
      archivedLists.add(l.id);
      continue;
    }
    folders[l.projectId] = (folders[l.projectId] ?? 0) + 1;
    updated[l.projectId] = _latest(
      updated[l.projectId],
      _latest(l.updatedAt, l.createdAt),
    );
  }
  for (final t in tasks) {
    if (t.projectId.isEmpty || archivedLists.contains(t.listId)) continue;
    tasksCount[t.projectId] = (tasksCount[t.projectId] ?? 0) + 1;
    if (!t.isDone) open[t.projectId] = (open[t.projectId] ?? 0) + 1;
    updated[t.projectId] = _latest(
      updated[t.projectId],
      _latest(t.updatedAt, t.createdAt),
    );
  }
  return {
    for (final p in projects)
      p.id: ProjectStats(
        folders: folders[p.id] ?? 0,
        tasks: tasksCount[p.id] ?? 0,
        openTasks: open[p.id] ?? 0,
        updatedAt: updated[p.id],
      ),
  };
});
