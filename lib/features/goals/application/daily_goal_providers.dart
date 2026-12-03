import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/application/user_profile.dart';
import '../../tasks/application/tasks_providers.dart';

/// Napi cél: a beállításokban állítható, alapból 5. A profilban tároljuk,
/// így minden eszközön ugyanaz.
final dailyGoalProvider = Provider<int>(
  (ref) =>
      ref.watch(userProfileProvider).value?.dailyGoal ??
      UserProfile.defaultDailyGoal,
);

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Éjfélkor újraindítja a providert.
void _resetAtMidnight(Ref ref) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(tomorrow.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
}

final _tasksDoneTodayProvider = StreamProvider<int>((ref) {
  _resetAtMidnight(ref);
  return ref
      .watch(tasksRepositoryProvider)
      .watchCompletedSince(_today())
      .map((tasks) => tasks.where((t) => t.isCompleted).length);
});

final _subtasksDoneTodayProvider = StreamProvider<int>((ref) {
  _resetAtMidnight(ref);
  final today = _today();
  return ref
      .watch(tasksRepositoryProvider)
      .watchSubtasksDoneSince(today)
      .map(
        (tasks) => tasks
            .expand((t) => t.subtasks)
            .where(
              (s) =>
                  s.isDone &&
                  s.completedAt != null &&
                  !s.completedAt!.isBefore(today),
            )
            .length,
      );
});

/// A ma elvégzett feladatok és részfeladatok száma. Éjfélkor magától
/// újraindul.
final completedTodayProvider = Provider<AsyncValue<int>>((ref) {
  final tasks = ref.watch(_tasksDoneTodayProvider);
  final subtasks = ref.watch(_subtasksDoneTodayProvider);
  return tasks.whenData((t) => t + (subtasks.value ?? 0));
});
