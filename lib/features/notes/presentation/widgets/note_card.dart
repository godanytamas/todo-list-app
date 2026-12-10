import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/actions_menu.dart';
import '../../application/note_lock_providers.dart';
import '../../domain/project_note.dart';
import '../note_actions.dart';

/// A jegyzet ikonja (a jegyzetlistában és a jegyzet fejlécében).
const noteIcon = Icons.sticky_note_2_rounded;

/// Egy jegyzet sora a projekt jegyzetlistájában: ikon, cím, egy soros
/// előnézet, utolsó módosítás, zár / privát jelzés és menü.
class NoteRow extends ConsumerWidget {
  const NoteRow({
    super.key,
    required this.note,
    required this.color,
    this.showMenu = true,
  });

  final ProjectNote note;
  final Color color;

  /// Az összefoglalóban csak a cím és az előnézet látszik, menü nélkül.
  final bool showMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final unlocked = ref.watch(unlockedNotesProvider).contains(note.id);
    final closed = note.isLocked && !unlocked;
    final updated = note.updatedAt ?? note.createdAt;
    // A zárolt jegyzet előnézete nem látszik.
    final preview = closed ? l10n.noteLocked : note.preview.trim();
    final meta = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppFontSizes.taskTileMeta,
      color: scheme.onSurfaceVariant,
    );
    return Material(
      key: Key('noteRow-${note.id}'),
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
        onTap: () => context.go(AppRoutes.note(note.projectId, note.id)),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            14,
            10,
            showMenu ? 4 : 14,
            10,
          ),
          child: Row(
            children: [
              Icon(noteIcon, color: color, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            note.title.isEmpty ? l10n.noteUntitled : note.title,
                            key: Key('noteTitle-${note.id}'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: AppFontSizes.taskTileTitle,
                            ),
                          ),
                        ),
                        if (note.isLocked) ...[
                          const SizedBox(width: 6),
                          Icon(
                            closed
                                ? Icons.lock_rounded
                                : Icons.lock_open_rounded,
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
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: meta,
                      ),
                    ],
                  ],
                ),
              ),
              if (updated != null) ...[
                const SizedBox(width: 12),
                Text(AppDates.friendly(updated, l10n), style: meta),
              ],
              if (showMenu)
                ActionsMenuButton(
                  key: Key('noteMenu-${note.id}'),
                  iconSize: 20,
                  actions: noteMenuActions(context, ref, note),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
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
