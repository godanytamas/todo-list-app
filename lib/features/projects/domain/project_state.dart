import '../../tasks/domain/todo_task.dart';

/// Egy projekt munkafolyamatának egy állapota (board oszlop), pl.
/// „Teendő”, „Folyamatban”, „Tesztelés”, „Kész”.
///
/// Az első állapot a kezdő, az utolsó a kész állapot: ide kerülő feladat
/// kipipáltnak számít.
class ProjectState {
  const ProjectState(this.id, this.name);

  final String id;

  /// Üres név: az alapállapotok (teendő, kész) a felület nyelvén
  /// jelennek meg.
  final String name;

  Map<String, Object?> toMap() => {'id': id, 'name': name};

  @override
  bool operator ==(Object other) =>
      other is ProjectState && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

abstract final class ProjectStates {
  static const todo = 'todo';
  static const done = 'done';

  /// Új projekt alapállapotai.
  static const defaults = [ProjectState(todo, ''), ProjectState(done, '')];

  /// A tárolt lista; ha hiányzik vagy kevesebb mint két elemű, az alap.
  static List<ProjectState> parse(Object? value) {
    if (value is! List) return defaults;
    final states = [
      for (final m in value)
        if (m is Map && m['id'] is String && (m['id'] as String).isNotEmpty)
          ProjectState(m['id'] as String, m['name'] as String? ?? ''),
    ];
    return states.length < 2 ? defaults : states;
  }

  /// A feladat aktuális állapota a projekt állapotai között: kész feladat
  /// az utolsóban, egyébként a tárolt (ha még létezik és nem a kész), vagy
  /// az elsőben.
  static String effectiveId(TodoTask task, List<ProjectState> states) {
    if (task.isDone) return states.last.id;
    final id = task.stateId;
    final valid = states.take(states.length - 1).any((s) => s.id == id);
    return valid ? id! : states.first.id;
  }
}
