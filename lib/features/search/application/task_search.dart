import '../../tasks/domain/priority.dart';
import '../../tasks/domain/todo_task.dart';

/// Melyik állapotú feladatok között keresünk.
enum TaskStatusFilter { open, done, all }

/// Keresési feltételek: szabad szöveg (cím, címke, leírás), címkék,
/// prioritások és állapot.
class TaskSearchFilter {
  const TaskSearchFilter({
    this.query = '',
    this.tags = const {},
    this.priorities = const {},
    this.projectIds = const {},
    this.status = TaskStatusFilter.open,
  });

  final String query;

  /// Mindegyik címkének rajta kell lennie a feladaton.
  final Set<String> tags;

  /// Ha nem üres, csak ezek a prioritások.
  final Set<Priority> priorities;

  /// Ha nem üres, csak ezekből a projektekből ('' = Gyors lista).
  final Set<String> projectIds;
  final TaskStatusFilter status;

  bool get isEmpty =>
      query.trim().isEmpty &&
      tags.isEmpty &&
      priorities.isEmpty &&
      projectIds.isEmpty;

  TaskSearchFilter copyWith({
    String? query,
    Set<String>? tags,
    Set<Priority>? priorities,
    Set<String>? projectIds,
    TaskStatusFilter? status,
  }) => TaskSearchFilter(
    query: query ?? this.query,
    tags: tags ?? this.tags,
    priorities: priorities ?? this.priorities,
    projectIds: projectIds ?? this.projectIds,
    status: status ?? this.status,
  );
}

abstract final class TaskSearch {
  static const _accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', //
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'ő': 'o', 'õ': 'o', //
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ű': 'u', //
    'ç': 'c', 'ñ': 'n', 'ß': 'ss',
  };

  /// Kisbetűs, ékezet nélküli alak: a „fűnyírás” a „funyiras” keresésre is
  /// megtalálható.
  static String normalize(String s) {
    final lower = s.toLowerCase();
    final b = StringBuffer();
    for (final ch in lower.split('')) {
      b.write(_accents[ch] ?? ch);
    }
    return b.toString();
  }

  /// A szűrésnek megfelelő feladatok. Minden keresőszónak szerepelnie kell
  /// a címben, egy címkében vagy a leírásban.
  static List<TodoTask> apply(List<TodoTask> tasks, TaskSearchFilter f) {
    final words = normalize(f.query)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final wantedTags = {for (final t in f.tags) normalize(t)};

    return tasks.where((t) {
      switch (f.status) {
        case TaskStatusFilter.open when t.isDone:
        case TaskStatusFilter.done when !t.isDone:
          return false;
        default:
      }
      if (f.priorities.isNotEmpty && !f.priorities.contains(t.priority)) {
        return false;
      }
      if (f.projectIds.isNotEmpty && !f.projectIds.contains(t.projectId)) {
        return false;
      }
      final tags = {for (final tag in t.tags) normalize(tag)};
      if (!tags.containsAll(wantedTags)) return false;
      if (words.isEmpty) return true;
      final haystack = [normalize(t.title), ...tags, normalize(t.notes)];
      return words.every((w) => haystack.any((h) => h.contains(w)));
    }).toList();
  }

  /// Címkék gyakoriság szerint csökkenő sorrendben (egyezésnél ábécé).
  static List<({String tag, int count})> tagUsage(List<TodoTask> tasks) {
    final counts = <String, int>{};
    for (final t in tasks) {
      for (final tag in t.tags.toSet()) {
        counts.update(tag, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    final list = [for (final e in counts.entries) (tag: e.key, count: e.value)];
    list.sort((a, b) {
      final c = b.count.compareTo(a.count);
      return c != 0 ? c : normalize(a.tag).compareTo(normalize(b.tag));
    });
    return list;
  }
}
