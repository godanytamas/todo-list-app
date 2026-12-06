import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../sync/application/sync_conflicts.dart';
import '../data/notes_repository.dart';
import '../domain/project_note.dart';

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => NotesRepository(
    ref.watch(userStoreProvider),
    members: (projectId) => ref.read(projectProvider(projectId))?.members,
    sync: ref.watch(syncWriterProvider),
  ),
);

/// Egy projekt összes jegyzete (az archiváltakkal együtt), létrehozás
/// szerinti sorrendben.
final _allProjectNotesProvider =
    StreamProvider.family<List<ProjectNote>, String>(
      (ref, projectId) =>
          ref.watch(notesRepositoryProvider).watchByProject(projectId),
    );

/// Egy projekt (nem archivált) jegyzetei, létrehozás szerinti sorrendben.
final projectNotesProvider =
    Provider.family<AsyncValue<List<ProjectNote>>, String>(
      (ref, projectId) => ref
          .watch(_allProjectNotesProvider(projectId))
          .whenData(
            (l) => [
              for (final n in l)
                if (!n.archived) n,
            ],
          ),
    );

/// Egy projekt archivált jegyzetei, a legutóbb archivált elöl.
final archivedNotesProvider =
    Provider.family<AsyncValue<List<ProjectNote>>, String>(
      (ref, projectId) =>
          ref.watch(_allProjectNotesProvider(projectId)).whenData((l) {
            final list = [
              for (final n in l)
                if (n.archived) n,
            ];
            final far = DateTime(9999);
            list.sort(
              (a, b) => (b.archivedAt ?? far).compareTo(a.archivedAt ?? far),
            );
            return list;
          }),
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
