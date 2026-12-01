import 'project_state.dart';

/// Projekt: feladatlisták csoportja saját színnel és ikonnal.
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    this.archived = false,
    this.createdAt,
    this.updatedAt,
    this.states = ProjectStates.defaults,
  });

  /// A munkafolyamat állapotai sorrendben (az utolsó a kész).
  final List<ProjectState> states;

  final String id;
  final String name;

  /// ARGB színkód (pl. 0xFF003049).
  final int colorValue;

  /// Az ikon kulcsa (a megjelenítés a UI rétegben dől el).
  final String iconKey;
  final bool archived;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Project copyWith({
    String? name,
    int? colorValue,
    String? iconKey,
    bool? archived,
    List<ProjectState>? states,
  }) => Project(
    id: id,
    name: name ?? this.name,
    colorValue: colorValue ?? this.colorValue,
    iconKey: iconKey ?? this.iconKey,
    archived: archived ?? this.archived,
    createdAt: createdAt,
    updatedAt: updatedAt,
    states: states ?? this.states,
  );
}
