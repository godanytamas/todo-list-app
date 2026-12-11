import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/widgets/project_breadcrumb.dart';
import '../../projects/presentation/widgets/project_row.dart';
import '../application/note_lock_providers.dart';
import '../application/notes_providers.dart';
import '../domain/project_note.dart';
import 'note_actions.dart';
import 'widgets/note_card.dart';
import '../../projects/presentation/widgets/project_view.dart';
import '../../../core/widgets/page_width.dart';

/// Egy projekt archivált jegyzetei. Innen lehet őket visszaállítani vagy
/// véglegesen törölni; rákoppintva megnyílnak (olvasásra, szerkesztésre).
class ArchivedNotesScreen extends ConsumerWidget {
  const ArchivedNotesScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final project = ref.watch(projectProvider(projectId));
    final async = ref.watch(archivedNotesProvider(projectId));

    if (project == null) {
      return Scaffold(
        appBar: AppBar(
          leading: shellMenuButton(context),
          actions: appBarActions(),
        ),
        body: ref.watch(projectsProvider).isLoading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.search_off, title: l10n.projectNotFound),
      );
    }

    final notes = async.value ?? const <ProjectNote>[];
    final color = Color(project.colorValue);
    final wide = Breakpoints.isWide(context);
    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        titleSpacing: Breakpoints.isWide(context) ? null : 8,
        title: ProjectBreadcrumb(
          project: project,
          subtitle: l10n.notesArchivedTitle,
          onBack: () => context.go(
            AppRoutes.projectSection(projectId, ProjectSection.notes),
          ),
        ),
        actions: appBarActions(),
      ),
      body: async.isLoading && notes.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : notes.isEmpty
          ? EmptyState(
              icon: Icons.archive_outlined,
              title: l10n.notesArchivedEmpty,
            )
          // Ugyanolyan lista, mint a projekteké: széles képernyőn
          // oszlopokban, fejléccel.
          : PageGutterBuilder(
              builder: (context, gutter) => ListView(
                key: const Key('archivedNotesList'),
                padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 96),
                children: [
                  if (wide) const _ArchivedNotesHeader(),
                  for (final n in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _ArchivedNoteRow(
                        note: n,
                        color: color,
                        wide: wide,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Oszlopszélességek (mint a projektlistában).
const _colDate = noteListDateWidth;
const _colActions = noteListMenuWidth;

/// A lista fejléce (csak széles képernyőn).
class _ArchivedNotesHeader extends StatelessWidget {
  const _ArchivedNotesHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 8),
      child: Row(
        children: [
          const SizedBox(width: 50),
          Expanded(child: Text(l10n.noteColName, style: style)),
          SizedBox(
            width: _colDate,
            child: Text(l10n.notesColArchived, style: style),
          ),
          SizedBox(
            width: _colDate,
            child: Text(l10n.projectsColUpdated, style: style),
          ),
          const SizedBox(width: _colActions),
        ],
      ),
    );
  }
}

/// Egy archivált jegyzet sora: ikon, cím, archiválás és utolsó módosítás
/// ideje, visszaállítás és végleges törlés. Széles képernyőn oszlopokban,
/// telefonon alcímben (mint a projektlista sorai).
class _ArchivedNoteRow extends ConsumerWidget {
  const _ArchivedNoteRow({
    required this.note,
    required this.color,
    required this.wide,
  });

  final ProjectNote note;
  final Color color;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Zárolt jegyzetet csak feloldás után lehet véglegesen törölni: addig a
    // gomb a feloldó képernyőt nyitja meg.
    final closed =
        note.isLocked && !ref.watch(unlockedNotesProvider).contains(note.id);
    void open() => context.go(AppRoutes.note(note.projectId, note.id));
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final archived = projectUpdatedLabel(context, note.archivedAt);
    final updated = projectUpdatedLabel(
      context,
      note.updatedAt ?? note.createdAt,
    );

    final icon = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
      child: Icon(
        note.isLocked ? Icons.lock_rounded : noteIcon,
        color: color,
        size: 20,
      ),
    );
    final title = Text(
      note.title.isEmpty ? l10n.noteUntitled : note.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleSmall,
    );
    // Visszaállítás és végleges törlés a „…” menüben.
    final actions = SizedBox(
      width: _colActions,
      child: ActionsMenuButton(
        key: Key('archivedNoteMenu-${note.id}'),
        iconSize: 20,
        actions: [
          MenuAction(
            key: Key('noteRestore-${note.id}'),
            icon: Icons.unarchive_outlined,
            label: l10n.noteRestore,
            onSelected: () =>
                setNoteArchived(context, ref, note, archived: false),
          ),
          MenuAction(
            key: Key('noteDeleteForever-${note.id}'),
            icon: Icons.delete_forever_outlined,
            label: l10n.noteDeleteForever,
            destructive: true,
            onSelected: closed
                ? open
                : () => unawaited(deleteNote(context, ref, note)),
          ),
        ],
      ),
    );

    final Widget content;
    if (wide) {
      content = Row(
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(child: title),
          SizedBox(
            width: _colDate,
            child: Text(archived, style: secondary),
          ),
          SizedBox(
            width: _colDate,
            child: Text(updated, style: secondary),
          ),
          actions,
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
                title,
                const SizedBox(height: 2),
                Text(
                  '${l10n.notesColArchived}: $archived',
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
          actions,
        ],
      );
    }

    return Card(
      key: Key('archivedNote-${note.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        hoverColor: AppTheme.cardHover(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: content,
        ),
      ),
    );
  }
}
