import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/breakpoints.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/widgets/count_badge.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../profile/application/user_profile.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/quick_add_field.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../application/home_providers.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../notifications/presentation/notifications_screen.dart';
import 'widgets/coffee_illustration.dart';
import '../../goals/presentation/daily_goal_chip.dart';

/// Összesítő: gyors lista (projekt nélküli feladatok), mai, közelgő és
/// kritikus feladatok.
///
/// Az itt kipipált feladatok a helyükön maradnak, amíg el nem navigálsz
/// az összesítőről.
class HomeScreen extends ConsumerStatefulWidget {
  /// Egy szegmensben legfeljebb ennyi feladat látszik.
  static const maxPerSection = 5;

  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Az itt kipipált feladatok (kész állapotú másolattal).
  final _justCompleted = <String, TodoTask>{};

  /// Új feladat az összesítőről: alapból projekt nélkül (gyors lista), a
  /// szerkesztőben áthelyezhető projektbe/mappába.
  void _newTask() {
    showTaskEditor(
      context,
      projectId: '',
      listId: '',
      onDoneChanged: _onDoneChanged,
    );
  }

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
    // Push értesítések: a főképernyőn maradnak, amíg el nem olvasod, vagy
    // a feladatuk el nem készül.
    final pending = ref.watch(pendingNotificationsProvider);
    final notifiedTasks = {for (final n in pending) n.taskId};
    final projects = ref.watch(projectsByIdProvider);
    final lists = ref.watch(allListsByIdProvider).value ?? const {};
    final name = (ref.watch(userProfileProvider).value ?? const UserProfile())
        .greetingName(
          user?.displayName,
          Localizations.localeOf(context).languageCode,
        );

    String contextOf(TodoTask t) => t.isQuick
        ? l10n.quickList
        : [
            projects[t.projectId]?.name,
            lists[t.listId]?.name,
          ].whereType<String>().join(' · ');

    final menu = shellMenuButton(context);
    final date = toBeginningOfSentenceCase(DateFormat.MMMMEEEEd().format(now));
    final narrow = !Breakpoints.isWide(context);
    // Telefonon a hosszú köszönés nem fér ki: ott mindig „Szia, Név!”.
    final greetingWord = narrow ? l10n.homeGreetingDay : _greeting(now, l10n);
    final greeting = Text(
      name == null || name.isEmpty
          ? l10n.homeGreeting(greetingWord)
          : l10n.homeGreetingNamed(greetingWord, name),
      overflow: TextOverflow.ellipsis,
    );
    final dateText = Text(
      date,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    return Scaffold(
      // A köszöntés és alatta a dátum a fejlécben (nem gördül el), egy
      // sorban a napi cél jelzővel. Telefonon a menü, a köszönés és a
      // számláló egy sorban, felül; a dátum alattuk.
      appBar: narrow
          ? AppBar(
              leading: menu,
              automaticallyImplyLeading: false,
              titleSpacing: menu == null ? 20 : 0,
              title: greeting,
              actions: appBarActions(),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: menu == null ? 20 : kToolbarHeight,
                    end: 16,
                    bottom: 8,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: dateText,
                  ),
                ),
              ),
            )
          : AppBar(
              leading: menu,
              automaticallyImplyLeading: false,
              toolbarHeight: 76,
              titleSpacing: menu == null ? 20 : 0,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [greeting, dateText],
              ),
              actions: appBarActions(),
            ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.taskNew,
        onPressed: _newTask,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: AsyncValueView(
          value: sections,
          data: (s) {
            final allClear =
                s.quick.isEmpty &&
                s.today.isEmpty &&
                s.upcoming.isEmpty &&
                s.urgent.isEmpty &&
                s.reminders.isEmpty &&
                pending.isEmpty;
            return CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
                  sliver: SliverToBoxAdapter(
                    child: QuickAddField(projectId: '', listId: ''),
                  ),
                ),
                if (allClear)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _AllClear(
                      title: l10n.homeAllClearTitle,
                      message: l10n.homeAllClearMessage,
                    ),
                  ),
                // Az olvasatlan értesítések legfelül.
                if (pending.isNotEmpty) ...[
                  _header(
                    context,
                    icon: Icons.notifications_active_rounded,
                    title: l10n.homeNotifications,
                    count: pending.length,
                    color: AppColors.accent,
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: pending.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final n = pending[i];
                        final repo = ref.read(notificationsRepositoryProvider);
                        return NotificationTile(
                          key: ValueKey('homeNotification-${n.id}'),
                          notification: n,
                          onTap: () =>
                              unawaited(openNotification(context, ref, n)),
                          onToggleRead: () => unawaited(repo.markRead(n.id)),
                          onDelete: () => unawaited(repo.delete(n.id)),
                        );
                      },
                    ),
                  ),
                ],
                // A sürgős feladatok elöl, külön szegmensben.
                ..._section(
                  context,
                  icon: Icons.flag_rounded,
                  title: l10n.homeUrgent,
                  segment: 'urgent',
                  tasks: s.urgent,
                  contextOf: contextOf,
                  color: AppColors.urgent,
                  // A szegmens már jelzi, a soron nem kell külön.
                  showUrgent: false,
                ),
                ..._section(
                  context,
                  icon: Icons.today_rounded,
                  title: l10n.homeToday,
                  segment: 'today',
                  tasks: s.today,
                  contextOf: contextOf,
                ),
                // Emlékeztetők: elérkezett vagy lejárt.
                ..._section(
                  context,
                  icon: Icons.notifications_active_rounded,
                  title: l10n.homeReminders,
                  segment: 'reminders',
                  // Ami fent értesítésként látszik, itt nem ismétlődik.
                  tasks: s.reminders
                      .where((t) => !notifiedTasks.contains(t.id))
                      .toList(),
                  contextOf: contextOf,
                  color: AppColors.accent,
                ),
                ..._section(
                  context,
                  icon: Icons.bolt_rounded,
                  title: l10n.quickList,
                  segment: 'quick',
                  tasks: s.quick,
                  contextOf: (_) => '',
                ),
                ..._section(
                  context,
                  icon: Icons.upcoming_rounded,
                  title: l10n.homeUpcoming,
                  segment: 'upcoming',
                  subtitle: l10n.homeUpcomingSubtitle(
                    HomeSections.upcomingDays,
                  ),
                  tasks: s.upcoming,
                  contextOf: contextOf,
                ),
                // Hely a lebegő + gombnak (üres oldalon nem kell, ott ne
                // legyen görgethető az oldal).
                if (!allClear)
                  const SliverToBoxAdapter(child: SizedBox(height: 96)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required int count,
    Color? color,
  }) {
    final theme = Theme.of(context);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      sliver: SliverToBoxAdapter(
        child: Row(
          children: [
            // Színes, lekerekített ikon a szekció címe előtt.
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: (color ?? theme.colorScheme.primary).withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(AppTheme.controlRadius),
              ),
              child: Icon(
                icon,
                size: 18,
                color: color ?? theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (count > 0) CountBadge(count: count, color: color),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String segment,
    String? subtitle,
    required List<TodoTask> tasks,
    required String Function(TodoTask) contextOf,
    Color? color,
    bool showUrgent = true,
  }) {
    // Az üres szekció meg sem jelenik.
    if (tasks.isEmpty) return const [];
    // Legfeljebb 5 elem; a többi a keresésben, a szegmensre szűrve.
    final shown = tasks.take(HomeScreen.maxPerSection).toList();
    final hidden = tasks.length - shown.length;
    return [
      _header(
        context,
        icon: icon,
        title: title,
        subtitle: subtitle,
        count: tasks.length,
        color: color,
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: shown.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) => TaskTile(
            key: ValueKey('$title-${shown[i].id}'),
            task: shown[i],
            contextLabel: contextOf(shown[i]).isEmpty
                ? null
                : contextOf(shown[i]),
            onDoneChanged: _onDoneChanged,
            showUrgent: showUrgent,
          ),
        ),
      ),
      if (hidden > 0)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Center(
              child: TextButton(
                key: Key('more-$segment'),
                onPressed: () => context.go(AppRoutes.search(segment: segment)),
                child: Text(context.l10n.homeMoreTasks(hidden)),
              ),
            ),
          ),
        ),
    ];
  }
}

/// Ha egyik szekcióban sincs feladat: nagy zen grafika és felirat.
class _AllClear extends StatelessWidget {
  const _AllClear({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CoffeeIllustration(
              // Kisebb képernyőn is elférjen görgetés nélkül.
              width: [
                MediaQuery.sizeOf(context).width - 80,
                MediaQuery.sizeOf(context).height * 0.6,
                360.0,
              ].reduce((a, b) => a < b ? a : b).clamp(160, 360).toDouble(),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
