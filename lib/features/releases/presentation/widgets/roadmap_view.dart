import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/empty_state.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/settings/app_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../../../core/widgets/page_width.dart';
import '../../../projects/domain/project.dart';
import '../../../projects/presentation/widgets/project_appearance.dart';
import '../../domain/release.dart';
import '../../domain/roadmap_layout.dart';
import 'release_ui.dart';

/// A roadmap időskálája (eszközönként megjegyezve).
final roadmapScaleProvider =
    NotifierProvider<RoadmapScaleNotifier, RoadmapScale>(
      RoadmapScaleNotifier.new,
    );

class RoadmapScaleNotifier extends Notifier<RoadmapScale> {
  static const _key = 'roadmapScale';

  @override
  RoadmapScale build() =>
      RoadmapScale.parse(ref.watch(sharedPreferencesProvider).getString(_key));

  Future<void> set(RoadmapScale v) async {
    state = v;
    await ref.read(sharedPreferencesProvider).setString(_key, v.name);
  }
}

/// Egy sáv a roadmapen: egy projekt és a release-ei.
class RoadmapLane {
  const RoadmapLane({required this.project, required this.releases});

  final Project project;
  final List<Release> releases;
}

/// Az időszak neve: „2027. jan.” vagy „2027 Q1”.
String roadmapPeriodLabel(
  DateTime period,
  RoadmapScale scale,
  AppLocalizations l10n,
) => scale == RoadmapScale.month
    ? DateFormat.yMMM().format(period)
    : l10n.roadmapQuarter((period.month - 1) ~/ 3 + 1, '${period.year}');

/// Havi / negyedéves váltó: két szűrőgomb (mint az értesítések szűrői).
class RoadmapScaleToggle extends ConsumerWidget {
  const RoadmapScaleToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = ref.watch(roadmapScaleProvider);
    Widget chip(RoadmapScale scale, String label) {
      final selected = current == scale;
      return ChoiceChip(
        key: Key('roadmapScale-${scale.name}'),
        label: Text(label),
        labelStyle: TextStyle(
          color: AppTheme.chipForeground(context, selected),
        ),
        showCheckmark: false,
        selected: selected,
        onSelected: (_) =>
            unawaited(ref.read(roadmapScaleProvider.notifier).set(scale)),
      );
    }

    return Wrap(
      key: const Key('roadmapScale'),
      spacing: 8,
      runSpacing: 8,
      children: [
        chip(RoadmapScale.month, l10n.roadmapMonths),
        chip(RoadmapScale.quarter, l10n.roadmapQuarters),
      ],
    );
  }
}

/// Roadmap: széles képernyőn idővonal (sávonként egy projekt, a release-ek
/// mérföldkőként ◆ vagy – kezdődátummal – sávként), telefonon függőleges
/// lista időszakonként. Koppintásra a release adatlapja nyílik. A lejárt,
/// még nem kiadott release piros.
class RoadmapView extends ConsumerWidget {
  const RoadmapView({
    super.key,
    required this.lanes,
    required this.progress,
    this.header = const [],
    this.showProjects = true,
    this.listOnly = false,
  });

  /// Széles képernyőn is a függőleges lista (a projekt roadmapje).
  final bool listOnly;

  final List<RoadmapLane> lanes;
  final Map<String, ReleaseProgress> progress;
  final List<Widget> header;

  /// Összesített nézet: sávonként a projekt neve.
  final bool showProjects;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scale = ref.watch(roadmapScaleProvider);
    final wide = Breakpoints.isWide(context) && !listOnly;
    final empty = lanes.every((l) => l.releases.isEmpty);
    final undated = [
      for (final lane in lanes)
        for (final r in lane.releases)
          if (r.targetDate == null) (lane.project, r),
    ];
    return PageGutterBuilder(
      builder: (context, gutter) => ListView(
        key: const Key('roadmapView'),
        // A lista középen, fix szélességgel; az idővonal kitölti a helyet.
        padding: wide
            ? const EdgeInsets.fromLTRB(16, 8, 16, 96)
            : EdgeInsets.fromLTRB(gutter, 8, gutter, 96),
        children: [
          ...header,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: const RoadmapScaleToggle(),
          ),
          const SizedBox(height: 12),
          if (empty)
            EmptyListText(l10n.roadmapEmpty, key: const Key('roadmapEmpty'))
          else if (wide)
            _Timeline(
              lanes: lanes,
              scale: scale,
              progress: progress,
              showProjects: showProjects,
            )
          else
            _RoadmapList(
              lanes: lanes,
              scale: scale,
              progress: progress,
              showProjects: showProjects,
            ),
          if (wide && undated.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l10n.roadmapUndated,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (p, r) in undated)
                  ActionChip(
                    key: Key('roadmapUndated-${r.id}'),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    avatar: CircleAvatar(
                      radius: 5,
                      backgroundColor: Color(r.colorOr(p.colorValue)),
                    ),
                    label: Text(
                      showProjects ? '${p.name} · ${r.name}' : r.name,
                    ),
                    onPressed: () => openRelease(context, r),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// --- Idővonal (széles képernyő) ---------------------------------------------

class _Timeline extends StatefulWidget {
  const _Timeline({
    required this.lanes,
    required this.scale,
    required this.progress,
    required this.showProjects,
  });

  final List<RoadmapLane> lanes;
  final RoadmapScale scale;
  final Map<String, ReleaseProgress> progress;
  final bool showProjects;

  static const headerHeight = 32.0;
  static const rowHeight = 34.0;
  static const lanePadding = 10.0;
  static const labelColumn = 180.0;
  static const labelWidth = 150.0;

  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final scale = widget.scale;
    final periodWidth = scale == RoadmapScale.month ? 140.0 : 220.0;
    final timeline = RoadmapTimeline.covering(
      [
        for (final lane in widget.lanes)
          for (final r in lane.releases) ...[?r.startDate, ?r.targetDate],
      ],
      scale: scale,
      now: now,
    );
    double x(DateTime d) => timeline.position(d) * periodWidth;
    final width = timeline.periods.length * periodWidth;
    final todayX = x(now);
    // Induláskor a mai nap közelébe görget.
    _scroll ??= ScrollController(
      initialScrollOffset: math.max(0, todayX - periodWidth),
    );

    final laneItems = [
      for (final lane in widget.lanes)
        layoutRoadmapRows(
          lane.releases,
          x: x,
          labelWidth: _Timeline.labelWidth,
        ),
    ];
    double laneHeight(List<RoadmapItem> items) =>
        math.max(1, items.fold(0, (m, i) => math.max(m, i.row + 1))) *
            _Timeline.rowHeight +
        2 * _Timeline.lanePadding;

    final grid = scheme.outlineVariant.withValues(alpha: 0.6);
    final timelineColumn = SizedBox(
      width: width,
      child: Stack(
        children: [
          // Időszakok elválasztói és a mai nap vonala.
          Positioned.fill(
            child: CustomPaint(
              painter: _GridPainter(
                periodWidth: periodWidth,
                count: timeline.periods.length,
                color: grid,
                todayX: todayX,
                todayColor: AppColors.roadmapToday,
                headerHeight: _Timeline.headerHeight,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: _Timeline.headerHeight,
                child: Row(
                  children: [
                    for (final p in timeline.periods)
                      SizedBox(
                        width: periodWidth,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8, top: 8),
                          child: Text(
                            roadmapPeriodLabel(p, scale, l10n),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppFontSizes.roadmapPeriod,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (var i = 0; i < widget.lanes.length; i++)
                Container(
                  height: laneHeight(laneItems[i]),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: grid)),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final item in laneItems[i])
                        Positioned(
                          left: item.start,
                          top:
                              _Timeline.lanePadding +
                              item.row * _Timeline.rowHeight,
                          height: _Timeline.rowHeight - 6,
                          child: _TimelineItem(
                            release: item.release,
                            project: widget.lanes[i].project,
                            barWidth: x(item.release.targetDate!) - item.start,
                            progress:
                                widget.progress[item.release.id] ??
                                ReleaseProgress.empty,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    return Container(
      key: const Key('roadmapTimeline'),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.02)
            : theme.inputDecorationTheme.fillColor ?? scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showProjects)
            SizedBox(
              width: _Timeline.labelColumn,
              child: Column(
                children: [
                  const SizedBox(height: _Timeline.headerHeight),
                  for (var i = 0; i < widget.lanes.length; i++)
                    Container(
                      height: laneHeight(laneItems[i]),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: grid),
                          right: BorderSide(color: grid),
                        ),
                      ),
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        spacing: 8,
                        children: [
                          ProjectAvatar(
                            colorValue: widget.lanes[i].project.colorValue,
                            iconKey: widget.lanes[i].project.iconKey,
                            size: 24,
                          ),
                          Expanded(
                            child: Text(
                              widget.lanes[i].project.name,
                              key: Key(
                                'roadmapLane-${widget.lanes[i].project.id}',
                              ),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: AppFontSizes.roadmapLane,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: Scrollbar(
              controller: _scroll,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: timelineColumn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.periodWidth,
    required this.count,
    required this.color,
    required this.todayX,
    required this.todayColor,
    required this.headerHeight,
  });

  final double periodWidth;
  final int count;
  final Color color;
  final double todayX;
  final Color todayColor;
  final double headerHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var i = 1; i < count; i++) {
      final dx = i * periodWidth;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), line);
    }
    final today = Paint()
      ..color = todayColor
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(todayX, headerHeight - 4),
      Offset(todayX, size.height),
      today,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.periodWidth != periodWidth ||
      old.count != count ||
      old.color != color ||
      old.todayX != todayX;
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.release,
    required this.project,
    required this.barWidth,
    required this.progress,
  });

  final Release release;
  final Project project;

  /// A sáv szélessége (kezdődátum nélkül ~7: csak a mérföldkő).
  final double barWidth;
  final ReleaseProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final overdue = release.isOverdue(DateTime.now());
    final color = overdue
        ? AppColors.releaseOverdue
        : Color(release.colorOr(project.colorValue));
    final isBar = barWidth > 10;
    final scheme = Theme.of(context).colorScheme;
    final d = release.targetDate!;
    return Tooltip(
      message: [
        '${project.name} · ${release.name}',
        '${releaseStatusLabel(release.status, l10n)} · ${formatReleaseDate(d)}',
        l10n.releaseProgress(
          progress.done,
          progress.total,
          (progress.ratio * 100).round(),
        ),
      ].join('\n'),
      child: InkWell(
        key: Key('roadmapItem-${release.id}'),
        borderRadius: BorderRadius.circular(6),
        onTap: () => openRelease(context, release),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isBar)
              Container(
                width: barWidth,
                height: 18,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: color, width: 1.2),
                ),
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: progress.ratio,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            // A mérföldkő (céldátum).
            Transform.translate(
              offset: Offset(isBar ? -7 : 0, 0),
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: release.isReleased ? color : scheme.surface,
                    border: Border.all(color: color, width: 2.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            SizedBox(width: isBar ? 2 : 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                release.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppFontSizes.roadmapLabel,
                  fontWeight: FontWeight.w600,
                  color: overdue ? AppColors.releaseOverdue : null,
                  decoration: release.isReleased
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Függőleges lista (telefon) ---------------------------------------------

/// A lista sorrendje: a legkésőbbi céldátum legfelül; a dátum nélküliek
/// a végén (név szerint).
int _latestFirst(Release a, Release b) {
  final da = a.targetDate, db = b.targetDate;
  if (da == null || db == null) return Release.compare(a, b);
  if (da != db) return db.compareTo(da);
  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

class _RoadmapList extends StatelessWidget {
  const _RoadmapList({
    required this.lanes,
    required this.scale,
    required this.progress,
    required this.showProjects,
  });

  final List<RoadmapLane> lanes;
  final RoadmapScale scale;
  final Map<String, ReleaseProgress> progress;
  final bool showProjects;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final all = [
      for (final lane in lanes)
        for (final r in lane.releases) (lane.project, r),
    ]..sort((a, b) => _latestFirst(a.$2, b.$2));
    final groups = <String, List<(Project, Release)>>{};
    for (final e in all) {
      final d = e.$2.targetDate;
      final key = d == null
          ? l10n.roadmapUndated
          : roadmapPeriodLabel(
              RoadmapTimeline.periodStart(d, scale),
              scale,
              l10n,
            );
      (groups[key] ??= []).add(e);
    }
    return Column(
      key: const Key('roadmapList'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final g in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              g.key,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final (p, r) in g.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RoadmapCard(
                project: p,
                release: r,
                progress: progress[r.id] ?? ReleaseProgress.empty,
                showProject: showProjects,
              ),
            ),
        ],
      ],
    );
  }
}

class _RoadmapCard extends StatelessWidget {
  const _RoadmapCard({
    required this.project,
    required this.release,
    required this.progress,
    required this.showProject,
  });

  final Project project;
  final Release release;
  final ReleaseProgress progress;
  final bool showProject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final overdue = release.isOverdue(DateTime.now());
    final color = Color(release.colorOr(project.colorValue));
    // Fehér kártya, a hover ugyanaz, mint a feladatkártyáké.
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('roadmapItem-${release.id}'),
        onTap: () => openRelease(context, release),
        hoverColor: AppTheme.cardHover(context),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: overdue
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(
                    color: AppColors.releaseOverdue,
                    width: 1.5,
                  ),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Row(
                children: [
                  Transform.rotate(
                    angle: math.pi / 4,
                    child: Container(
                      width: 10,
                      height: 10,
                      color: overdue ? AppColors.releaseOverdue : color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      showProject
                          ? '${project.name} · ${release.name}'
                          : release.name,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: AppFontSizes.releaseTitle,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  ReleaseStatusChip(status: release.status),
                ],
              ),
              Row(
                children: [
                  ReleaseDateLabel(release: release),
                  const Spacer(),
                  Text(
                    '${progress.done}/${progress.total}',
                    style: TextStyle(
                      fontSize: AppFontSizes.releaseMeta,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              ReleaseProgressBar(progress: progress),
            ],
          ),
        ),
      ),
    );
  }
}
