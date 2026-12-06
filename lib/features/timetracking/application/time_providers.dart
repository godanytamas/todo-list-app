import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../search/application/search_providers.dart';
import '../data/time_entries_repository.dart';
import '../domain/time_entry.dart';

final timeEntriesRepositoryProvider = Provider<TimeEntriesRepository>(
  (ref) => TimeEntriesRepository(ref.watch(userStoreProvider)),
);

/// Az összes látható feladat összes bejegyzése (az archivált projekteké
/// is, hogy a régebbi hónapok kimutatása ne változzon archiváláskor).
final allTimeEntriesProvider = Provider<AsyncValue<List<TaskTimeEntry>>>(
  (ref) => ref
      .watch(rawAllTasksProvider)
      .whenData(
        (tasks) => [
          for (final t in tasks)
            for (final e in t.timeEntries)
              (
                entry: e,
                taskId: t.id,
                taskTitle: t.title,
                projectId: t.projectId,
              ),
        ],
      ),
);
