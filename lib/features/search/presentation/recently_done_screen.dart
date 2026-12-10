import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/page_width.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../application/search_providers.dart';

/// A lezárt feladatok, a lezárás ideje szerint csökkenő sorrendben,
/// naponként csoportosítva.
class RecentlyDoneScreen extends ConsumerWidget {
  const RecentlyDoneScreen({super.key});

  /// Ennyi feladatot mutatunk legfeljebb.
  static const limit = 100;

  /// Lezárt feladatok, a legutóbb lezárt elöl. A még szerverre nem ért
  /// lezárás (nincs időbélyeg) a legfrissebbnek számít.
  static List<TodoTask> sorted(List<TodoTask> tasks, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final done = tasks.where((t) => t.isDone).toList()
      ..sort((a, b) => (b.completedAt ?? n).compareTo(a.completedAt ?? n));
    return done.take(limit).toList();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final projects = ref.watch(projectsByIdProvider);

    String? contextOf(TodoTask t) {
      final label = t.isQuick
          ? l10n.quickList
          : projects[t.projectId]?.name ?? '';
      return label.isEmpty ? null : label;
    }

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navRecentlyDone),
        actions: appBarActions(),
      ),
      body: AsyncValueView(
        value: ref.watch(allTasksProvider),
        data: (all) {
          final now = DateTime.now();
          final done = sorted(all, now: now);
          if (done.isEmpty) {
            return EmptyState(
              icon: Icons.task_alt,
              title: l10n.recentlyDoneEmpty,
            );
          }
          return PageGutterBuilder(
            builder: (context, gutter) => ListView(
              padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
              children: recentlyDoneTiles(context, done, contextOf: contextOf),
            ),
          );
        },
      ),
    );
  }
}

/// A lezárt feladatok sorai naponként csoportosítva (napcím, majd a nap
/// feladatai). A globális és a projekt „Nemrég lezárt” listája is ezt
/// használja.
List<Widget> recentlyDoneTiles(
  BuildContext context,
  List<TodoTask> done, {
  String? Function(TodoTask)? contextOf,
}) {
  final l10n = context.l10n;
  final theme = Theme.of(context);
  final now = DateTime.now();
  String? lastDay;
  return [
    for (final t in done) ...[
      if (AppDates.friendly(t.completedAt ?? now, l10n) != lastDay)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
          child: Text(
            lastDay = AppDates.friendly(t.completedAt ?? now, l10n),
            // Ugyanolyan, mint a ráfordított idő kimutatás szakaszcímei.
            style: theme.textTheme.labelLarge,
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TaskTile(
          key: ValueKey(t.id),
          task: t,
          contextLabel: contextOf?.call(t),
          showCompletedAt: true,
        ),
      ),
    ],
  ];
}
