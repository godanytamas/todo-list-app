/// Egy projekt oldalai (az oldalmenü projekt menüpontjai).
///
/// Az összefoglaló a projekt címe (`/project/:id`), a többi a saját
/// alcímén nyílik (pl. `/project/:id/tasks`).
enum ProjectSection {
  summary,
  notes,
  tasks,

  /// Csak széles képernyőn; telefonon a lista nézet jelenik meg helyette.
  board,

  /// Release-ek szerint csoportosítva (Pro).
  releases,

  /// Idővonal (Pro).
  roadmap;

  /// Csak fizetős projektben érhető el.
  bool get isPro => this == releases || this == roadmap;

  /// Az oldal útvonal-szegmense (az összefoglalónak nincs).
  String? get segment => this == summary ? null : name;

  static ProjectSection? tryParse(String? v) =>
      values.where((x) => x.name == v).firstOrNull;
}

/// Hol vagyunk a projekten belül: az aktuális címből (pl.
/// `/project/p1/note/n1`) a projekt és a kiemelendő menüpont.
///
/// Null, ha a cím nem egy projekt oldala. A projekt beállításainál a
/// projekt menü látszik, de egyik menüpont sincs kiemelve ([section] null).
({String projectId, ProjectSection? section})? projectLocation(
  String location,
) {
  final parts = Uri.parse(location).pathSegments;
  if (parts.length < 2 || parts.first != 'project' || parts[1].isEmpty) {
    return null;
  }
  final id = parts[1];
  if (parts.length == 2) {
    return (projectId: id, section: ProjectSection.summary);
  }
  final section = switch (parts[2]) {
    'note' || 'notes' => ProjectSection.notes,
    'release' => ProjectSection.releases,
    _ => ProjectSection.tryParse(parts[2]),
  };
  return (projectId: id, section: section);
}
