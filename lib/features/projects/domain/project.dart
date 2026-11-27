/// Projekt: feladatlisták csoportja saját színnel és ikonnal.
class Project {
  const Project({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    this.archived = false,
    this.createdAt,
  });

  final String id;
  final String name;

  /// ARGB színkód (pl. 0xFF4F6BED).
  final int colorValue;

  /// Az ikon kulcsa (a megjelenítés a UI rétegben dől el).
  final String iconKey;
  final bool archived;
  final DateTime? createdAt;

  Project copyWith({
    String? name,
    int? colorValue,
    String? iconKey,
    bool? archived,
  }) =>
      Project(
        id: id,
        name: name ?? this.name,
        colorValue: colorValue ?? this.colorValue,
        iconKey: iconKey ?? this.iconKey,
        archived: archived ?? this.archived,
        createdAt: createdAt,
      );
}
