import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../notes/application/notes_providers.dart';
import '../../notes/domain/project_note.dart';
import '../../notes/presentation/widgets/note_card.dart';
import '../../tasks/presentation/widgets/task_kind.dart';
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

/// A keresés találati szekciói.
enum SearchSection {
  tasks,
  notes;

  static SearchSection? tryParse(String? v) =>
      values.where((s) => s.name == v).firstOrNull;
}

/// Keresés és szűrés: szabad szöveg a feladatokban (cím, címke, leírás)
/// és a jegyzetekben (cím, tartalom), szekciókra bontva. Szűrők: állapot,
/// sürgős, típus, címkék, projektek. A címkefelhőből indítva a címke
/// előre ki van választva.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({
    super.key,
    this.initialQuery = '',
    this.initialTag,
    this.initialSegment,
    this.only,
  });

  /// Egy szekció összes találata („További találatok”); null: összesítve.
  final SearchSection? only;

  /// Összesítve szekciónként legfeljebb ennyi találat (ha mindkettőben
  /// van); a többi a „További találatok” gombbal.
  static const maxPerSection = 5;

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
    final notes = (ref.watch(allNotesByIdProvider).value ?? const {}).values
        .toList();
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
          final noteResults = NoteSearch.apply(notes, _filter);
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
                      // Sürgős: egyetlen kapcsoló gomb.
                      FilterChip(
                        key: const Key('filterUrgent'),
                        avatar: Icon(
                          Icons.flag_rounded,
                          size: 16,
                          color: _filter.urgentOnly
                              ? AppTheme.chipForeground(context, true)
                              : AppColors.urgent,
                        ),
                        label: Text(l10n.taskUrgent),
                        labelStyle: TextStyle(
                          color: AppTheme.chipForeground(
                            context,
                            _filter.urgentOnly,
                          ),
                        ),
                        showCheckmark: false,
                        selected: _filter.urgentOnly,
                        onSelected: (v) =>
                            _update(_filter.copyWith(urgentOnly: v)),
                      ),
                      FilterSelect<TaskType>(
                        key: const Key('filterType'),
                        label: l10n.taskType,
                        icon: Icons.category_outlined,
                        options: [
                          for (final t in TaskType.values)
                            FilterOption(
                              t,
                              taskTypeLabel(t, l10n),
                              leading: Icon(
                                taskTypeIcon(t),
                                size: 18,
                                color: taskTypeColor(t, theme.colorScheme),
                              ),
                            ),
                        ],
                        selected: _filter.types,
                        onChanged: (s) => _update(_filter.copyWith(types: s)),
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
                        FilterClearChip(
                          key: const Key('searchClearFilters'),
                          label: l10n.searchClear,
                          onPressed: () {
                            _query.clear();
                            _update(TaskSearchFilter(status: _filter.status));
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_filter.isEmpty)
                  _Hint(text: l10n.searchPrompt, icon: Icons.manage_search)
                else if (results.isEmpty && noteResults.isEmpty)
                  _Hint(text: l10n.searchNoResults, icon: Icons.search_off)
                else
                  ..._results(context, results, noteResults, contextOf),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Szekciók (Feladatok, Jegyzetek). Ha mindkettőben van találat,
  /// szekciónként legfeljebb 5, a többi a „További találatok” gombbal; ha
  /// csak az egyikben, mind látszik. Egy szekció összes találata vissza
  /// gombbal.
  List<Widget> _results(
    BuildContext context,
    List<TodoTask> tasks,
    List<ProjectNote> notes,
    String Function(TodoTask) contextOf,
  ) {
    final l10n = context.l10n;
    final projects = ref.watch(projectsByIdProvider);
    final only = widget.only;
    final both = tasks.isNotEmpty && notes.isNotEmpty;
    final limit = only == null && both ? SearchScreen.maxPerSection : null;

    void goTo(SearchSection? s) => context.go(
      AppRoutes.search(
        query: widget.initialQuery,
        tag: widget.initialTag,
        segment: widget.initialSegment,
        type: s?.name,
      ),
    );

    Widget item(Widget child, Key key) => ContentWidth(
      key: key,
      child: Padding(padding: const EdgeInsets.only(bottom: 8), child: child),
    );

    List<Widget> section(
      SearchSection s,
      String title,
      int count,
      List<Widget> Function(int? limit) items,
    ) => [
      ContentWidth(
        key: Key('searchSection-${s.name}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$title ($count)',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              if (limit != null && count > limit)
                TextButton(
                  key: Key('searchMore-${s.name}'),
                  onPressed: () => goTo(s),
                  child: Text(l10n.searchMoreResults),
                ),
            ],
          ),
        ),
      ),
      ...items(limit),
    ];

    final taskSection = section(
      SearchSection.tasks,
      l10n.searchSectionTasks,
      tasks.length,
      (limit) => [
        for (final t in tasks.take(limit ?? tasks.length))
          item(
            TaskTile(
              task: t,
              contextLabel: contextOf(t).isEmpty ? null : contextOf(t),
            ),
            ValueKey(t.id),
          ),
      ],
    );
    final noteSection = section(
      SearchSection.notes,
      l10n.searchSectionNotes,
      notes.length,
      (limit) => [
        for (final n in notes.take(limit ?? notes.length))
          item(
            NoteRow(
              note: n,
              color: Color(
                projects[n.projectId]?.colorValue ?? AppColors.brand.toARGB32(),
              ),
              showMenu: false,
              dateBelow: true,
              contextLabel: projects[n.projectId]?.name,
            ),
            ValueKey('note-${n.id}'),
          ),
      ],
    );

    if (only != null) {
      return [
        ContentWidth(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('searchBack'),
              onPressed: () => goTo(null),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text(l10n.searchBackToAll),
            ),
          ),
        ),
        if (only == SearchSection.tasks) ...taskSection else ...noteSection,
      ];
    }
    return [
      if (tasks.isNotEmpty) ...taskSection,
      if (tasks.isNotEmpty && notes.isNotEmpty) const SizedBox(height: 12),
      if (notes.isNotEmpty) ...noteSection,
    ];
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
