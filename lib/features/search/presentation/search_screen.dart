import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/page_width.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/task_tile.dart';
import '../application/search_providers.dart';
import '../application/task_search.dart';
import 'filter_select.dart';

/// Keresés és szűrés: szabad szöveg (cím, címke, leírás), címkék,
/// prioritás és állapot. A címkefelhőből indítva a címke előre ki van
/// választva.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    this.initialQuery = '',
    this.initialTag,
    this.initialSegment,
  });

  final String initialQuery;
  final String? initialTag;

  /// Az összesítő szegmense, ahonnan a „További feladatok” ide vezet.
  final String? initialSegment;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _query = TextEditingController(text: widget.initialQuery);
  late TaskSearchFilter _filter = _initialFilter();

  TaskSearchFilter _initialFilter() =>
      (TaskSearchFilter.forSegment(widget.initialSegment) ??
              const TaskSearchFilter())
          .copyWith(query: widget.initialQuery, tags: {?widget.initialTag});

  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    // Új címke a címkefelhőből, miközben a keresés már nyitva van.
    if (old.initialTag != widget.initialTag ||
        old.initialQuery != widget.initialQuery ||
        old.initialSegment != widget.initialSegment) {
      _query.text = widget.initialQuery;
      _filter = _initialFilter();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _update(TaskSearchFilter f) => setState(() => _filter = f);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tasks = ref.watch(allTasksProvider);
    final usage = ref.watch(tagUsageProvider);
    final projects = ref.watch(projectsByIdProvider);

    String contextOf(TodoTask t) =>
        t.isQuick ? l10n.quickList : projects[t.projectId]?.name ?? '';

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navSearch),
        actions: appBarActions(),
      ),
      body: AsyncValueView(
        value: tasks,
        data: (all) {
          final results = _filter.isEmpty
              ? const <TodoTask>[]
              : TaskSearch.apply(all, _filter);
          // A keresőmező, a szűrők és a találatok is a közös
          // tartalomszélességen, középen (a lista szélétől széléig).
          return PageGutterBuilder(
            builder: (context, gutter) => ListView(
              padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
              children: [
                TextField(
                  key: const Key('searchField'),
                  controller: _query,
                  autofocus:
                      widget.initialTag == null &&
                      widget.initialSegment == null,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.searchHint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.searchClear,
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _query.clear();
                              _update(_filter.copyWith(query: ''));
                            },
                          ),
                  ),
                  onChanged: (v) => _update(_filter.copyWith(query: v)),
                ),
                const SizedBox(height: 12),
                // Szűrők: állapot (egy), prioritás, címke, projekt (több).
                // Egy sorban, vízszintesen görgethető (mint az értesítések
                // szűrői), telefonon sem tör több sorba.
                SingleChildScrollView(
                  key: const Key('searchFilters'),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 8,
                    children: [
                      FilterSelect<TaskStatusFilter>(
                        key: const Key('filterStatus'),
                        label: l10n.searchStatus,
                        icon: Icons.check_circle_outline,
                        multiple: false,
                        options: [
                          FilterOption(
                            TaskStatusFilter.open,
                            l10n.searchStatusOpen,
                          ),
                          FilterOption(
                            TaskStatusFilter.done,
                            l10n.searchStatusDone,
                          ),
                          FilterOption(
                            TaskStatusFilter.all,
                            l10n.searchStatusAll,
                          ),
                        ],
                        selected: {_filter.status},
                        onChanged: (s) =>
                            _update(_filter.copyWith(status: s.first)),
                      ),
                      FilterSelect<bool>(
                        key: const Key('filterUrgent'),
                        label: l10n.searchUrgency,
                        icon: Icons.outlined_flag_rounded,
                        multiple: false,
                        options: [
                          FilterOption(false, l10n.searchUrgencyAll),
                          FilterOption(
                            true,
                            l10n.taskUrgent,
                            leading: const Icon(
                              Icons.flag_rounded,
                              size: 18,
                              color: AppColors.urgent,
                            ),
                          ),
                        ],
                        selected: {_filter.urgentOnly},
                        onChanged: (s) =>
                            _update(_filter.copyWith(urgentOnly: s.first)),
                      ),
                      FilterSelect<DueFilter>(
                        key: const Key('filterDue'),
                        label: l10n.searchDue,
                        icon: Icons.event_outlined,
                        multiple: false,
                        options: [
                          FilterOption(DueFilter.any, l10n.searchDueAny),
                          FilterOption(DueFilter.today, l10n.searchDueToday),
                          FilterOption(
                            DueFilter.upcoming,
                            l10n.searchDueUpcoming,
                          ),
                          FilterOption(DueFilter.reminded, l10n.homeReminders),
                        ],
                        selected: {_filter.due},
                        onChanged: (s) =>
                            _update(_filter.copyWith(due: s.first)),
                      ),
                      FilterSelect<String>(
                        key: const Key('filterTags'),
                        label: l10n.searchTags,
                        icon: Icons.sell_outlined,
                        options: [
                          for (final u in usage)
                            FilterOption(u.tag, u.tag, trailing: '${u.count}'),
                        ],
                        selected: _filter.tags,
                        onChanged: (s) => _update(_filter.copyWith(tags: s)),
                      ),
                      FilterSelect<String>(
                        key: const Key('filterProjects'),
                        label: l10n.searchProjects,
                        icon: Icons.folder_outlined,
                        options: [
                          FilterOption(
                            '',
                            l10n.quickList,
                            leading: const Icon(Icons.bolt_rounded, size: 18),
                          ),
                          for (final p in projects.values.where(
                            (p) => !p.archived,
                          ))
                            FilterOption(
                              p.id,
                              p.name,
                              leading: Icon(
                                Icons.circle,
                                size: 12,
                                color: Color(p.colorValue),
                              ),
                            ),
                        ],
                        selected: _filter.projectIds,
                        onChanged: (s) =>
                            _update(_filter.copyWith(projectIds: s)),
                      ),
                      if (!_filter.isEmpty)
                        TextButton(
                          onPressed: () {
                            _query.clear();
                            _update(TaskSearchFilter(status: _filter.status));
                          },
                          child: Text(l10n.searchClear),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_filter.isEmpty)
                  _Hint(text: l10n.searchPrompt, icon: Icons.manage_search)
                else if (results.isEmpty)
                  _Hint(text: l10n.searchNoResults, icon: Icons.search_off)
                else ...[
                  ContentWidth(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          l10n.searchResults(results.length),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (final t in results)
                    ContentWidth(
                      key: ValueKey(t.id),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TaskTile(
                          task: t,
                          contextLabel: contextOf(t).isEmpty
                              ? null
                              : contextOf(t),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 48, color: color.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}
