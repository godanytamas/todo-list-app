import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../application/home_providers.dart';

/// Főoldal: mai, közelgő és kritikus feladatok.
///
/// Az itt kipipált feladatok a helyükön maradnak, amíg el nem navigálsz
/// a főoldalról.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Az itt kipipált feladatok (kész állapotú másolattal).
  final _justCompleted = <String, TodoTask>{};

  void _onDoneChanged(TodoTask task, bool done) {
    setState(() {
      if (done) {
        _justCompleted[task.id] = task.copyWith(isDone: true);
      } else {
        _justCompleted.remove(task.id);
      }
    });
  }

  String _greeting(DateTime now, AppLocalizations l10n) {
    if (now.hour < 10) return l10n.homeGreetingMorning;
    if (now.hour < 18) return l10n.homeGreetingDay;
    return l10n.homeGreetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final user = ref.watch(authStateProvider).value;
    final now = DateTime.now();
    final sections = ref.watch(openTasksProvider).whenData((open) {
      final openIds = {for (final t in open) t.id};
      return HomeSections.build([
        ...open,
        ..._justCompleted.values.where((t) => !openIds.contains(t.id)),
      ], now);
    });
    final projects = ref.watch(projectsByIdProvider);
    final lists = ref.watch(allListsByIdProvider).value ?? const {};
    final name = user?.displayName?.split(' ').first;

    String contextOf(TodoTask t) => [
      projects[t.projectId]?.name,
      lists[t.listId]?.name,
    ].whereType<String>().join(' · ');

    final menu = shellMenuButton(context);
    return Scaffold(
      appBar: menu == null ? null : AppBar(leading: menu),
      body: SafeArea(
        child: AsyncValueView(
          value: sections,
          data: (s) => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name == null || name.isEmpty
                            ? l10n.homeGreeting(_greeting(now, l10n))
                            : l10n.homeGreetingNamed(
                                _greeting(now, l10n),
                                name,
                              ),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        toBeginningOfSentenceCase(
                          DateFormat.MMMMEEEEd().format(now),
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ..._section(
                context,
                icon: Icons.today_rounded,
                title: l10n.homeToday,
                empty: l10n.homeTodayEmpty,
                tasks: s.today,
                contextOf: contextOf,
              ),
              ..._section(
                context,
                icon: Icons.upcoming_rounded,
                title: l10n.homeUpcoming,
                subtitle: l10n.homeUpcomingSubtitle(HomeSections.upcomingDays),
                empty: l10n.homeUpcomingEmpty,
                tasks: s.upcoming,
                contextOf: contextOf,
              ),
              ..._section(
                context,
                icon: Icons.priority_high_rounded,
                title: l10n.homeCritical,
                empty: l10n.homeCriticalEmpty,
                tasks: s.critical,
                contextOf: contextOf,
                color: const Color(0xFFE5484D),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required String empty,
    required List<TodoTask> tasks,
    required String Function(TodoTask) contextOf,
    Color? color,
  }) {
    final theme = Theme.of(context);
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Icon(icon, size: 20, color: color ?? theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (tasks.isNotEmpty)
                Text(
                  '${tasks.length}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
      if (tasks.isEmpty)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Text(
              empty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: tasks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) => TaskTile(
              key: ValueKey('$title-${tasks[i].id}'),
              task: tasks[i],
              contextLabel: contextOf(tasks[i]),
              onDoneChanged: _onDoneChanged,
            ),
          ),
        ),
    ];
  }
}
