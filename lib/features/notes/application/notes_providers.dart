import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../data/notes_repository.dart';
import '../domain/project_note.dart';

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => NotesRepository(
    ref.watch(userStoreProvider),
    members: (projectId) => ref.read(projectProvider(projectId))?.members,
  ),
);

/// Egy projekt jegyzetei, létrehozás szerinti sorrendben.
final projectNotesProvider = StreamProvider.family<List<ProjectNote>, String>(
  (ref, projectId) =>
      ref.watch(notesRepositoryProvider).watchByProject(projectId),
);

/// Minden jegyzet azonosító szerint.
final allNotesByIdProvider = StreamProvider<Map<String, ProjectNote>>(
  (ref) => ref
      .watch(notesRepositoryProvider)
      .watchAll()
      .map((notes) => {for (final n in notes) n.id: n}),
);

/// Egy jegyzet.
final noteProvider = StreamProvider.family<ProjectNote?, String>(
  (ref, id) => ref.watch(notesRepositoryProvider).watch(id),
);
