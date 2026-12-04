import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../search/application/search_providers.dart';
import '../../notes/application/notes_providers.dart';
import 'projects_providers.dart';

/// Egy projekt összesítője a projektlistához.
class ProjectStats {
  const ProjectStats({
    this.notes = 0,
    this.tasks = 0,
    this.openTasks = 0,
    this.updatedAt,
  });

  /// A jegyzetek száma.
  final int notes;

  /// Az összes feladat.
  final int tasks;
  final int openTasks;

  /// A projekt, a jegyzetei vagy a feladatai közül a legutóbbi módosítás.
  final DateTime? updatedAt;
}

DateTime? _latest(DateTime? a, DateTime? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.isAfter(b) ? a : b;
}

/// Projektenkénti összesítő: jegyzetek, feladatok, utolsó módosítás.
final projectStatsProvider = Provider<Map<String, ProjectStats>>((ref) {
  final projects = ref.watch(projectsProvider).value ?? const [];
  final notes = ref.watch(allNotesByIdProvider).value ?? const {};
  final tasks = ref.watch(rawAllTasksProvider).value ?? const [];

  final noteCount = <String, int>{};
  final tasksCount = <String, int>{};
  final open = <String, int>{};
  final updated = <String, DateTime?>{
    for (final p in projects) p.id: _latest(p.updatedAt, p.createdAt),
  };
  for (final n in notes.values) {
    if (n.archived) continue;
    noteCount[n.projectId] = (noteCount[n.projectId] ?? 0) + 1;
    updated[n.projectId] = _latest(
      updated[n.projectId],
      _latest(n.updatedAt, n.createdAt),
    );
  }
  for (final t in tasks) {
    if (t.projectId.isEmpty) continue;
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
        notes: noteCount[p.id] ?? 0,
        tasks: tasksCount[p.id] ?? 0,
        openTasks: open[p.id] ?? 0,
        updatedAt: updated[p.id],
      ),
  };
});
