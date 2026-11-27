import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../projects/application/projects_providers.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../application/home_providers.dart';

/// Nyitólap: mai, közelgő és kritikus feladatok.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting(DateTime now) {
    if (now.hour < 10) return 'Jó reggelt';
    if (now.hour < 18) return 'Szia';
    return 'Jó estét';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final sections = ref.watch(homeSectionsProvider);
    final projects = ref.watch(projectsByIdProvider);
    final lists = ref.watch(allListsByIdProvider).value ?? const {};
    final now = DateTime.now();
    final name = user?.displayName?.split(' ').first;

    String contextOf(TodoTask t) => [
          projects[t.projectId]?.name,
          lists[t.listId]?.name,
        ].whereType<String>().join(' · ');

    return Scaffold(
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
                            ? '${_greeting(now)}!'
                            : '${_greeting(now)}, $name!',
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        toBeginningOfSentenceCase(
                          DateFormat.MMMMEEEEd('hu').format(now),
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
                title: 'Mai feladatok',
                empty: 'Mára nincs feladat. 🎉',
                tasks: s.today,
                contextOf: contextOf,
              ),
              ..._section(
                context,
                icon: Icons.upcoming_rounded,
                title: 'Közelgő feladatok',
                subtitle: 'következő ${HomeSections.upcomingDays} nap',
                empty: 'Nincs közelgő határidő.',
                tasks: s.upcoming,
                contextOf: contextOf,
              ),
              ..._section(
                context,
                icon: Icons.priority_high_rounded,
                title: 'Kritikus feladatok',
                empty: 'Nincs kritikus feladat.',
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
              Text(title, style: theme.textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const Spacer(),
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
            ),
          ),
        ),
    ];
  }
}
