import 'package:lucide_icons_flutter/lucide_icons_200.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../application/project_stats.dart';
import '../../domain/project.dart';
import 'project_appearance.dart';

/// Széles képernyőn ennyi hely jut az oszlopoknak.
const _colNotes = 96.0;
const _colTasks = 132.0;
const _colUpdated = 156.0;
const _colMenu = 48.0;

/// A „mikor frissült” rövid szövege: ma időponttal, máskor dátummal.
String projectUpdatedLabel(BuildContext context, DateTime? at) {
  if (at == null) return '–';
  final today = AppDates.isSameDay(at, DateTime.now());
  return AppDates.friendly(at, context.l10n, withTime: today);
}

/// A projektlista fejléce (csak széles képernyőn).
class ProjectListHeader extends StatelessWidget {
  const ProjectListHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
      child: Row(
        children: [
          const SizedBox(width: 50),
          Expanded(child: Text(l10n.projectsColName, style: style)),
          SizedBox(
            width: _colNotes,
            child: Text(l10n.projectsColNotes, style: style),
          ),
          SizedBox(
            width: _colTasks,
            child: Text(l10n.projectsColTasks, style: style),
          ),
          SizedBox(
            width: _colUpdated,
            child: Text(l10n.projectsColUpdated, style: style),
          ),
          const SizedBox(width: _colMenu),
        ],
      ),
    );
  }
}

/// Egy projekt sora a listában: ikon, név, jegyzetek és feladatok száma,
/// utolsó módosítás. Széles képernyőn oszlopokban, telefonon alcímben.
class ProjectRow extends StatelessWidget {
  const ProjectRow({
    super.key,
    required this.project,
    required this.stats,
    required this.wide,
    required this.onTap,
    required this.onSettings,
  });

  final Project project;
  final ProjectStats stats;
  final bool wide;
  final VoidCallback onTap;

  /// A fogaskerék: a projekt beállításai.
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final muted = project.archived;
    final color = muted ? scheme.outline : Color(project.colorValue);
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontSize: AppFontSizes.projectRowMeta,
    );
    final tasksText = stats.tasks == 0
        ? l10n.projectsTaskCount(0)
        : '${l10n.projectsTaskCount(stats.tasks)} · '
              '${l10n.projectsOpenCount(stats.openTasks)}';
    final updated = projectUpdatedLabel(context, stats.updatedAt);

    final icon = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
      alignment: Alignment.center,
      child: ProjectGlyph(
        key: Key('projectRowIcon-${project.id}'),
        iconKey: project.iconKey,
        color: color,
        size: ProjectAppearance.isCustom(project.iconKey) ? 20 : 16,
      ),
    );
    final name = Row(
      children: [
        Flexible(
          child: Text(
            project.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: muted ? scheme.onSurfaceVariant : null,
            ),
          ),
        ),
        // Megosztott projekt jelölése.
        if (project.isShared) ...[
          const SizedBox(width: 6),
          SharedProjectMark(key: Key('projectShared-${project.id}')),
        ],
      ],
    );

    // Vékony vonalú fogaskerék, mint a projekt fejlécében.
    final settings = IconButton(
      key: Key('projectSettings-${project.id}'),
      tooltip: l10n.projectSettingsTooltip,
      color: scheme.onSurfaceVariant,
      iconSize: 18,
      visualDensity: VisualDensity.compact,
      icon: const Icon(LucideIcons200.settings),
      onPressed: onSettings,
    );

    final Widget content;
    if (wide) {
      content = Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(child: name),
          SizedBox(
            width: _colNotes,
            child: Text(l10n.projectsNoteCount(stats.notes), style: secondary),
          ),
          SizedBox(
            width: _colTasks,
            child: Text(tasksText, style: secondary),
          ),
          SizedBox(
            width: _colUpdated,
            child: Text(
              updated,
              style: secondary?.copyWith(
                fontFamily: AppTheme.monoFamily,
                fontSize: AppFontSizes.projectRowUpdated,
              ),
            ),
          ),
          SizedBox(width: _colMenu, child: settings),
        ],
      );
    } else {
      content = Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                const SizedBox(height: 2),
                Text(
                  '${l10n.projectsNoteCount(stats.notes)} · $tasksText',
                  style: secondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  l10n.projectsUpdated(updated),
                  style: secondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          settings,
        ],
      );
    }

    return Card(
      key: Key('projectRow-${project.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppTheme.cardHover(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
          child: content,
        ),
      ),
    );
  }
}

/// Megosztott projekt jele (a nevek mellett).
class SharedProjectMark extends StatelessWidget {
  const SharedProjectMark({super.key, this.size = 16, this.color});

  final double size;

  /// Alapból szürke (onSurfaceVariant).
  final Color? color;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: context.l10n.shareSharedProject,
    child: Icon(
      Icons.group_outlined,
      size: size,
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}
