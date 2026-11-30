import 'folder_lock.dart';

/// Egy projekten belüli feladatlista (mappa).
class ProjectList {
  const ProjectList({
    required this.id,
    required this.projectId,
    required this.name,
    this.createdAt,
    this.lock,
  });

  final String id;
  final String projectId;
  final String name;
  final DateTime? createdAt;

  /// Jelszavas zár (null: nincs zárolva).
  final FolderLock? lock;

  bool get isLocked => lock != null;

  ProjectList copyWith({String? name}) => ProjectList(
    id: id,
    projectId: projectId,
    name: name ?? this.name,
    createdAt: createdAt,
    lock: lock,
  );
}
