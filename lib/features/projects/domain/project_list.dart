/// Egy projekten belüli feladatlista.
class ProjectList {
  const ProjectList({
    required this.id,
    required this.projectId,
    required this.name,
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String name;
  final DateTime? createdAt;

  ProjectList copyWith({String? name}) => ProjectList(
        id: id,
        projectId: projectId,
        name: name ?? this.name,
        createdAt: createdAt,
      );
}
