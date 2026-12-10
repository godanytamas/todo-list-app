import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../search/application/search_providers.dart';
import '../../subscription/presentation/pro_gate.dart';
import '../../tasks/domain/todo_task.dart';
import '../application/releases_providers.dart';
import '../domain/release.dart';
import 'widgets/roadmap_view.dart';

/// Összesített roadmap (`/roadmap`): minden projekt egy sáv, benne a
/// release-ei. Csak azok a projektek látszanak, amelyekben a release-ek
/// használhatók (Pro / Team csomag).
class RoadmapScreen extends ConsumerWidget {
  const RoadmapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final projects = ref.watch(releaseProjectsProvider);
    final releases = ref.watch(allReleasesProvider);
    final tasks = ref.watch(allTasksProvider).value ?? const <TodoTask>[];
    final byProject = <String, List<Release>>{};
    for (final r in releases.value ?? const <Release>[]) {
      (byProject[r.projectId] ??= []).add(r);
    }
    final lanes = [
      for (final p in projects)
        if (byProject[p.id]?.isNotEmpty ?? false)
          RoadmapLane(project: p, releases: byProject[p.id]!),
    ];
    final progress = {
      for (final lane in lanes)
        for (final r in lane.releases) r.id: ReleaseProgress.of(r.id, tasks),
    };

    final Widget body;
    if (projects.isEmpty) {
      body = EmptyState(
        key: const Key('roadmapProOnly'),
        icon: Icons.timeline_outlined,
        title: l10n.roadmapProTitle,
        message: l10n.proReleases,
        action: FilledButton(
          onPressed: () =>
              unawaited(showProRequired(context, l10n.proReleases)),
          child: Text(l10n.proLearnMore),
        ),
      );
    } else if (releases.isLoading && !releases.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = RoadmapView(lanes: lanes, progress: progress);
    }

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navRoadmap),
        actions: appBarActions(),
      ),
      body: body,
    );
  }
}
