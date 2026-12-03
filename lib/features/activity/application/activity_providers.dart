import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/firebase_providers.dart';
import '../data/activity_repository.dart';
import '../domain/activity_entry.dart';

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(ref.watch(userStoreProvider)),
);

/// Egy feladat tevékenységnaplója (legfrissebb elöl).
final taskActivityProvider = StreamProvider.autoDispose
    .family<List<ActivityEntry>, ({String projectId, String taskId})>(
      (ref, key) => ref
          .watch(activityRepositoryProvider)
          .watchTask(key.projectId, key.taskId),
    );
