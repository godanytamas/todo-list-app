import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../tasks/application/tasks_providers.dart';

/// Napi cél: ennyi feladatot szeretnénk naponta elvégezni.
const dailyGoal = 5;

/// A ma elvégzett feladatok száma. Éjfélkor magától újraindul.
final completedTodayProvider = StreamProvider<int>((ref) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(tomorrow.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref
      .watch(tasksRepositoryProvider)
      .watchCompletedSince(today)
      .map((tasks) => tasks.where((t) => t.isDone).length);
});
