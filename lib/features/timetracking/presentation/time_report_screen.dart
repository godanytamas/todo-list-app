import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/page_width.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../sharing/presentation/member_label.dart';
import '../../tasks/presentation/widgets/task_editor_sheet.dart';
import '../../tasks/application/tasks_providers.dart';
import '../application/time_providers.dart';
import '../domain/time_entry.dart';
import 'duration_format.dart';
import 'time_report_export.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/presentation/pro_gate.dart';

/// Havi kimutatás a ráfordított időről: összesen, naponként,
/// projektenként, személyenként és feladatonként. Alapból a saját idő;
/// megosztott projektekben a „Mindenki” nézet a többi tag idejét is
/// mutatja.
class TimeReportScreen extends ConsumerStatefulWidget {
  const TimeReportScreen({super.key});

  @override
  ConsumerState<TimeReportScreen> createState() => _TimeReportScreenState();
}

class _TimeReportScreenState extends ConsumerState<TimeReportScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  bool _everyone = false;

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  void _shift(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final me = ref.watch(currentUidProvider);
    final projects = ref.watch(projectsByIdProvider);
    final all = ref.watch(allTimeEntriesProvider);
    final hasOthers = all.value?.any((e) => e.entry.uid != me) ?? false;
    final everyone = _everyone && hasOthers;
    final report = all.value == null
        ? null
        : MonthlyTimeReport.build(
            all.value!,
            _month,
            uid: everyone ? null : me,
          );

    String projectName(String id) => id.isEmpty
        ? l10n.quickList
        : projects[id]?.name ?? l10n.timeReportDeletedTask;

    String personName(String uid) =>
        memberLabel(l10n, _projectOf(projects.values, uid), uid, me: me);

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navTimeReport),
        actions: appBarActions([
          _ExportButton(
            export: report == null || report.isEmpty
                ? null
                : TimeReportExport(
                    report: report,
                    l10n: l10n,
                    projectName: projectName,
                    personName: personName,
                  ),
          ),
        ]),
      ),
      body: AsyncValueView(
        value: all,
        data: (_) {
          final r = report!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PageWidth.content,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MonthBar(
                        month: _month,
                        canGoForward: !_isCurrentMonth,
                        onShift: _shift,
                      ),
                      if (hasOthers) ...[
                        const SizedBox(height: 8),
                        Center(
                          child: SegmentedButton<bool>(
                            key: const Key('timeReportScope'),
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: false,
                                label: Text(l10n.timeMine),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text(l10n.timeEveryone),
                              ),
                            ],
                            selected: {everyone},
                            onSelectionChanged: (s) =>
                                setState(() => _everyone = s.first),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (r.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 48),
                          child: EmptyState(
                            icon: Icons.timer_outlined,
                            title: l10n.timeReportEmpty,
                          ),
                        )
                      else
                        ..._content(
                          context,
                          r,
                          everyone: everyone,
                          projects: projects,
                          projectName: projectName,
                          personName: personName,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    MonthlyTimeReport r, {
    required bool everyone,
    required Map<String, Project> projects,
    required String Function(String) projectName,
    required String Function(String) personName,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final total = r.totalMinutes;
    final titles = {for (final e in r.entries) e.taskId: e.taskTitle};
    final taskProject = {for (final e in r.entries) e.taskId: e.projectId};
    final byUser = r.byUser;
    return [
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.timeReportTotal,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(
              formatMinutes(l10n, total),
              key: const Key('timeReportTotal'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
            Text(
              l10n.timeReportActiveDays(r.activeDays),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            _DayBars(
              month: r.month,
              days: r.byDayAndProject,
              // A legtöbbet ráfordított projekt van alul.
              order: [for (final p in r.byProject) p.key],
              colorOf: (id) {
                final p = projects[id];
                // Gyors lista vagy törölt projekt: semleges szín.
                return p == null
                    ? Theme.of(context).colorScheme.outline
                    : Color(p.colorValue);
              },
              nameOf: projectName,
            ),
          ],
        ),
      ),
      _Header(l10n.timeReportByProject),
      _Card(
        child: Column(
          children: [
            for (final p in r.byProject)
              _ShareRow(
                leading: Icon(
                  Icons.circle,
                  size: 12,
                  color: p.key.isEmpty
                      ? scheme.outline
                      : projects[p.key] == null
                      ? scheme.outline
                      : Color(projects[p.key]!.colorValue),
                ),
                label: projectName(p.key),
                minutes: p.value,
                total: total,
              ),
          ],
        ),
      ),
      if (everyone && byUser.length > 1) ...[
        _Header(l10n.timeReportByPerson),
        _Card(
          child: Column(
            children: [
              for (final u in byUser)
                _ShareRow(
                  leading: MemberAvatar(label: personName(u.key), size: 22),
                  label: personName(u.key),
                  minutes: u.value,
                  total: total,
                ),
            ],
          ),
        ),
      ],
      _Header(l10n.timeReportByTask),
      _Card(
        child: Column(
          children: [
            for (final t in r.byTask)
              _ShareRow(
                key: Key('timeReportTask-${t.key}'),
                label: titles[t.key] ?? '',
                sublabel: projectName(taskProject[t.key] ?? ''),
                minutes: t.value,
                total: total,
                onTap: () => unawaited(_openTask(t.key)),
              ),
          ],
        ),
      ),
      _Header(l10n.timeReportEntries),
      _Card(
        child: Column(
          children: [
            for (final e in r.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  e.entry.note.isEmpty
                      ? e.taskTitle
                      : '${e.taskTitle} · ${e.entry.note}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  [
                    AppDates.friendly(e.entry.day, l10n),
                    projectName(e.projectId),
                    if (everyone) personName(e.entry.uid),
                  ].join(' · '),
                ),
                trailing: Text(
                  formatMinutes(l10n, e.entry.minutes),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () => unawaited(_openTask(e.taskId)),
              ),
          ],
        ),
      ),
    ];
  }

  Future<void> _openTask(String id) async {
    final task = await ref.read(tasksRepositoryProvider).get(id);
    if (task == null || !mounted) return;
    openTask(context, task);
  }

  /// Egy olyan projekt, amelyben a tag neve ismert (a névhez).
  static Project? _projectOf(Iterable<Project> projects, String uid) {
    for (final p in projects) {
      if ((p.memberInfo[uid]?.label ?? '').isNotEmpty) return p;
    }
    return null;
  }
}

/// Export gomb: vágólap, CSV, PDF. Pro funkció; free csomagban „Pro
/// funkció” üzenetet ad.
class _ExportButton extends ConsumerWidget {
  const _ExportButton({required this.export});

  /// Null, ha nincs mit exportálni.
  final TimeReportExport? export;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final allowed = ref.watch(myLimitsProvider).timeExport;
    final export = this.export;
    if (!allowed) {
      return IconButton(
        key: const Key('timeReportExport'),
        tooltip: l10n.timeReportExport,
        icon: const Icon(Icons.file_download_outlined),
        onPressed: () => showProRequired(context, l10n.proExport),
      );
    }
    if (export == null) {
      return IconButton(
        key: const Key('timeReportExport'),
        tooltip: l10n.timeReportExport,
        icon: const Icon(Icons.file_download_outlined),
        onPressed: null,
      );
    }

    Future<void> save(bool pdf) async {
      try {
        if (await export.save(asPdf: pdf) && context.mounted) {
          showSnack(context, l10n.timeReportSaved);
        }
      } catch (e) {
        debugPrint('Export failed: $e');
        if (context.mounted) showSnack(context, l10n.timeReportExportFailed);
      }
    }

    return ActionsMenuButton(
      key: const Key('timeReportExport'),
      icon: Icons.file_download_outlined,
      actions: [
        MenuAction(
          key: const Key('timeReportCopy'),
          icon: Icons.copy_all_outlined,
          label: l10n.timeReportCopy,
          onSelected: () {
            unawaited(Clipboard.setData(ClipboardData(text: export.tsv())));
            showSnack(context, l10n.timeReportCopied);
          },
        ),
        MenuAction(
          key: const Key('timeReportCsv'),
          icon: Icons.table_chart_outlined,
          label: l10n.timeReportCsv,
          onSelected: () => unawaited(save(false)),
        ),
        MenuAction(
          key: const Key('timeReportPdf'),
          icon: Icons.picture_as_pdf_outlined,
          label: l10n.timeReportPdf,
          onSelected: () => unawaited(save(true)),
        ),
      ],
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.month,
    required this.canGoForward,
    required this.onShift,
  });

  final DateTime month;
  final bool canGoForward;
  final void Function(int) onShift;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          key: const Key('timeReportPrev'),
          tooltip: l10n.timeReportPrevMonth,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onShift(-1),
        ),
        SizedBox(
          width: 200,
          child: Text(
            DateFormat.yMMMM().format(month),
            key: const Key('timeReportMonth'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          key: const Key('timeReportNext'),
          tooltip: l10n.timeReportNextMonth,
          icon: const Icon(Icons.chevron_right),
          onPressed: canGoForward ? () => onShift(1) : null,
        ),
      ],
    );
  }
}

/// Oszlopdiagram a hónap napjaira: egy nap oszlopa a projektek színeiből
/// áll, egymás fölött, a napi ráfordításuk arányában.
class _DayBars extends StatelessWidget {
  const _DayBars({
    required this.month,
    required this.days,
    required this.order,
    required this.colorOf,
    required this.nameOf,
  });

  final DateTime month;

  /// Naponként: projekt → perc.
  final List<Map<String, int>> days;

  /// A projektek sorrendje alulról felfelé (a havi összeg szerint).
  final List<String> order;
  final Color Function(String projectId) colorOf;
  final String Function(String projectId) nameOf;

  static const height = 72.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    int total(Map<String, int> d) => d.values.fold(0, (a, b) => a + b);
    final max = days.fold(0, (a, d) => total(d) > a ? total(d) : a);
    final muted = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: scheme.onSurfaceVariant);
    Widget bar(int i) {
      final day = days[i];
      final sum = total(day);
      final date = DateFormat.MMMd().format(
        DateTime(month.year, month.month, i + 1),
      );
      final ids = [
        for (final id in order)
          if ((day[id] ?? 0) > 0) id,
      ];
      final tooltip = [
        '$date: ${formatMinutes(l10n, sum)}',
        if (ids.length > 1)
          for (final id in ids.reversed)
            '${nameOf(id)}: ${formatMinutes(l10n, day[id]!)}',
      ].join('\n');
      final barHeight = max == 0 || sum == 0
          ? 2.0
          : 4 + (height - 4) * sum / max;
      return Tooltip(
        message: tooltip,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          height: barHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.outlineVariant,
            borderRadius: BorderRadius.circular(2),
          ),
          child: sum == 0
              ? null
              : Column(
                  verticalDirection: VerticalDirection.up,
                  children: [
                    for (final id in ids)
                      Expanded(
                        // Az arány ezrelékben (a Flex egész számot vár).
                        flex: (day[id]! * 1000 / sum).round().clamp(1, 1000),
                        child: ColoredBox(
                          key: ValueKey('dayBar-${i + 1}-$id'),
                          color: colorOf(id),
                          child: const SizedBox.expand(),
                        ),
                      ),
                  ],
                ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.timeReportByDay,
          child: SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++) Expanded(child: bar(i)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('1', style: muted),
            Text('${days.length}', style: muted),
          ],
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(text, style: Theme.of(context).textTheme.labelLarge),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

/// Egy sor a részesedés sávjával (az összes időhöz mérve).
class _ShareRow extends StatelessWidget {
  const _ShareRow({
    super.key,
    this.leading,
    required this.label,
    this.sublabel,
    required this.minutes,
    required this.total,
    this.onTap,
  });

  final Widget? leading;
  final String label;
  final String? sublabel;
  final int minutes;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 10)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (sublabel != null)
                        Text(
                          sublabel!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  formatMinutes(l10n, minutes),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Text(
                    '${(minutes * 100 / (total == 0 ? 1 : total)).round()}%',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : minutes / total,
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
