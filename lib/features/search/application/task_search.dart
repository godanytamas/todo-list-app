import '../../../core/utils/date_utils.dart';
import '../../notes/domain/project_note.dart';
import '../../tasks/domain/todo_task.dart';

/// Melyik állapotú feladatok között keresünk.
enum TaskStatusFilter { open, done, all }

/// Határidő szerinti szűrés (az összesítő szegmenseivel egyezően).
enum DueFilter {
  any,
  today,
  upcoming,

  /// Az emlékeztető ideje elérkezett vagy már elmúlt.
  reminded,
}

/// Keresési feltételek: szabad szöveg (cím, címke, leírás), címkék,
/// projektek, sürgősség és állapot.
class TaskSearchFilter {
  const TaskSearchFilter({
    this.query = '',
    this.tags = const {},
    this.urgentOnly = false,
    this.projectIds = const {},
    this.status = TaskStatusFilter.open,
    this.due = DueFilter.any,
    this.types = const {},
  });

  /// Az összesítő egy szegmensének megfelelő szűrő ('urgent', 'today',
  /// 'upcoming', 'quick'); ismeretlen névre null.
  static TaskSearchFilter? forSegment(String? segment) => switch (segment) {
    'urgent' => const TaskSearchFilter(urgentOnly: true),
    'today' => const TaskSearchFilter(due: DueFilter.today),
    'upcoming' => const TaskSearchFilter(due: DueFilter.upcoming),
    'reminders' => const TaskSearchFilter(due: DueFilter.reminded),
    'quick' => const TaskSearchFilter(projectIds: {''}),
    _ => null,
  };

  final String query;

  /// Mindegyik címkének rajta kell lennie a feladaton.
  final Set<String> tags;

  /// Csak a sürgős feladatok.
  final bool urgentOnly;

  /// Ha nem üres, csak ezekből a projektekből ('' = Gyors lista).
  final Set<String> projectIds;
  final TaskStatusFilter status;
  final DueFilter due;

  /// Ha nem üres, csak ezek a típusok (feladat, hiba, kérdés).
  final Set<TaskType> types;

  bool get isEmpty =>
      query.trim().isEmpty &&
      tags.isEmpty &&
      !urgentOnly &&
      projectIds.isEmpty &&
      types.isEmpty &&
      due == DueFilter.any;

  /// Csak feladatokra értelmezhető szűrő van beállítva (címke, sürgősség,
  /// típus, határidő, lezártak): ilyenkor jegyzetek nem jelennek meg.
  bool get tasksOnly =>
      tags.isNotEmpty ||
      urgentOnly ||
      types.isNotEmpty ||
      due != DueFilter.any ||
      status == TaskStatusFilter.done;

  TaskSearchFilter copyWith({
    String? query,
    Set<String>? tags,
    bool? urgentOnly,
    Set<String>? projectIds,
    TaskStatusFilter? status,
    DueFilter? due,
    Set<TaskType>? types,
  }) => TaskSearchFilter(
    query: query ?? this.query,
    tags: tags ?? this.tags,
    urgentOnly: urgentOnly ?? this.urgentOnly,
    projectIds: projectIds ?? this.projectIds,
    status: status ?? this.status,
    due: due ?? this.due,
    types: types ?? this.types,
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
  static List<TodoTask> apply(
    List<TodoTask> tasks,
    TaskSearchFilter f, {
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();
    final endToday = AppDates.endOfDay(n);
    final endUpcoming = AppDates.endOfDay(n.add(const Duration(days: 7)));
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
      if (f.urgentOnly && !t.isUrgent) return false;
      if (f.types.isNotEmpty && !f.types.contains(t.type)) return false;
      final dueAt = t.dueDate;
      switch (f.due) {
        case DueFilter.today when dueAt == null || dueAt.isAfter(endToday):
        case DueFilter.upcoming
            when dueAt == null ||
                !dueAt.isAfter(endToday) ||
                dueAt.isAfter(endUpcoming):
          return false;
        case DueFilter.reminded
            when t.remindAt == null || t.remindAt!.isAfter(n):
          return false;
        default:
      }
      if (f.projectIds.isNotEmpty && !f.projectIds.contains(t.projectId)) {
        return false;
      }
      final tags = {for (final tag in t.tags) normalize(tag)};
      // A címkék között VAGY kapcsolat: elég, ha egy kiválasztott rajta van.
      if (wantedTags.isNotEmpty && !wantedTags.any(tags.contains)) {
        return false;
      }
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

/// Keresés a jegyzetekben: cím és szöveges tartalom. A zárolt (titkos)
/// jegyzetekben nem keresünk; az archiváltak is találatok (a lista
/// jelzi), a nem archiváltak után, a legutóbb módosított elöl.
abstract final class NoteSearch {
  static List<ProjectNote> apply(List<ProjectNote> notes, TaskSearchFilter f) {
    final words = TaskSearch.normalize(f.query)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    // Csak beírt szövegre, és csak ha nincs feladatra vonatkozó szűrő.
    if (words.isEmpty || f.tasksOnly) return const [];
    final list = notes.where((n) {
      if (n.isLocked) return false;
      if (f.projectIds.isNotEmpty && !f.projectIds.contains(n.projectId)) {
        return false;
      }
      final haystack =
          '${TaskSearch.normalize(n.title)}\n'
          '${TaskSearch.normalize(notePlainText(n.content))}';
      return words.every(haystack.contains);
    }).toList();
    final far = DateTime(0);
    list.sort((a, b) {
      if (a.archived != b.archived) return a.archived ? 1 : -1;
      return (b.updatedAt ?? b.createdAt ?? far).compareTo(
        a.updatedAt ?? a.createdAt ?? far,
      );
    });
    return list;
  }
}
