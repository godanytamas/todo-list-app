import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../../projects/presentation/widgets/project_row.dart';
import '../../../../core/widgets/actions_menu.dart';
import '../../application/note_lock_providers.dart';
import '../../domain/project_note.dart';
import '../note_actions.dart';

/// A jegyzet ikonja (a jegyzetlistában és a jegyzet fejlécében).
const noteIcon = Icons.sticky_note_2_rounded;

/// A jegyzetlisták oszlopszélességei (jegyzetek, archivált jegyzetek).
const noteListDateWidth = 156.0;

/// A „…” menü oszlopa.
const noteListMenuWidth = 48.0;

/// A jegyzetlista fejléce (csak széles képernyőn): Jegyzet, Utoljára
/// frissítve. Ugyanolyan, mint az archivált jegyzeteké.
class NoteListHeader extends StatelessWidget {
  const NoteListHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      key: const Key('noteListHeader'),
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 8),
      child: Row(
        children: [
          const SizedBox(width: 50),
          Expanded(child: Text(l10n.noteColName, style: style)),
          SizedBox(
            width: noteListDateWidth,
            child: Text(l10n.projectsColUpdated, style: style),
          ),
          const SizedBox(width: noteListMenuWidth),
        ],
      ),
    );
  }
}

/// Egy jegyzet sora a projekt jegyzetlistájában (mint az archivált
/// jegyzeteké): ikon, cím, utolsó módosítás, „…” menü. Széles
/// képernyőn oszlopokban, telefonon a dátum az előnézet alatt.
class NoteRow extends ConsumerWidget {
  const NoteRow({
    super.key,
    required this.note,
    required this.color,
    this.showMenu = true,
    this.dateBelow = false,
  });

  final ProjectNote note;
  final Color color;

  /// Az összefoglalóban menü nélkül.
  final bool showMenu;

  /// A dátum mindig a cím alatt („Utoljára frissítve: …”), külön
  /// oszlop nélkül (az összefoglalóban).
  final bool dateBelow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final wide = Breakpoints.isWide(context) && !dateBelow;
    final unlocked = ref.watch(unlockedNotesProvider).contains(note.id);
    final closed = note.isLocked && !unlocked;
    final updated = projectUpdatedLabel(
      context,
      note.updatedAt ?? note.createdAt,
    );
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    final icon = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      ),
      child: Icon(noteIcon, color: color, size: 20),
    );
    final title = Row(
      children: [
        Flexible(
          child: Text(
            note.title.isEmpty ? l10n.noteUntitled : note.title,
            key: Key('noteTitle-${note.id}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (note.isLocked) ...[
          const SizedBox(width: 6),
          Icon(
            closed ? Icons.lock_rounded : Icons.lock_open_rounded,
            key: Key('noteLockIcon-${note.id}'),
            size: 15,
            color: color,
          ),
        ],
        if (note.isPrivate) ...[
          const SizedBox(width: 6),
          Tooltip(
            message: l10n.notePrivateHint,
            child: Icon(
              Icons.visibility_off_outlined,
              key: Key('notePrivateIcon-${note.id}'),
              size: 15,
              color: color,
            ),
          ),
        ],
      ],
    );
    final menu = showMenu
        ? SizedBox(
            width: noteListMenuWidth,
            child: ActionsMenuButton(
              key: Key('noteMenu-${note.id}'),
              iconSize: 20,
              actions: noteMenuActions(context, ref, note),
            ),
          )
        : const SizedBox(width: 8);

    final content = Row(
      children: [
        icon,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              if (!wide) ...[
                const SizedBox(height: 2),
                Text(
                  dateBelow
                      ? l10n.noteLastUpdated(updated)
                      : l10n.projectsUpdated(updated),
                  key: Key('noteUpdated-${note.id}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: secondary,
                ),
              ],
            ],
          ),
        ),
        if (wide)
          SizedBox(
            width: noteListDateWidth,
            child: Text(updated, style: secondary),
          ),
        menu,
      ],
    );

    return Card(
      key: Key('noteRow-${note.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(AppRoutes.note(note.projectId, note.id)),
        hoverColor: AppTheme.cardHover(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: content,
        ),
      ),
    );
  }
}

/// „Új jegyzet” gomb a jegyzetlista fölött, jobbra (szöveges gomb „+”
/// ikonnal, mint az összefoglaló „Mind” gombja).
class NewNoteButton extends ConsumerWidget {
  const NewNoteButton({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    key: const Key('noteNew'),
    onPressed: () => createNote(context, ref, projectId),
    icon: const Icon(Icons.add, size: 18),
    label: Text(context.l10n.noteNew),
  );
}
