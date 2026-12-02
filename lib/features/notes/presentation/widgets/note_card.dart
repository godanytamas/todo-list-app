import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/actions_menu.dart';
import '../../../../core/widgets/blob_decoration.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../application/note_lock_providers.dart';
import '../../domain/project_note.dart';
import '../note_actions.dart';

const noteCardWidth = 200.0;
const noteCardHeight = 92.0;

/// A jegyzet ikonja (a projekt oldalán és a jegyzet fejlécében).
const noteIcon = Icons.sticky_note_2_rounded;

/// Jegyzet kártya a projekt oldalán: cím, előnézet, zár jelzés, menü.
class NoteCard extends ConsumerWidget {
  const NoteCard({super.key, required this.note, required this.color});

  final ProjectNote note;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final unlocked = ref.watch(unlockedNotesProvider).contains(note.id);
    final closed = note.isLocked && !unlocked;
    return SizedBox(
      width: noteCardWidth,
      height: noteCardHeight,
      child: Card(
        key: Key('noteCard-${note.id}'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: Color.alphaBlend(
          color.withValues(alpha: 0.14),
          theme.colorScheme.surfaceContainerLowest,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        ),
        child: Stack(
          children: [
            BlobDecoration(
              color: color.withValues(alpha: 0.12),
              secondary: color.withValues(alpha: 0.18),
              seed: note.id.hashCode,
              scale: 1.3,
            ),
            InkWell(
              onTap: () => context.go(AppRoutes.note(note.projectId, note.id)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 2, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(noteIcon, color: color, size: 26),
                        if (note.isLocked) ...[
                          const SizedBox(width: 4),
                          Icon(
                            closed
                                ? Icons.lock_rounded
                                : Icons.lock_open_rounded,
                            key: Key('noteLockIcon-${note.id}'),
                            size: 18,
                            color: color,
                          ),
                        ],
                        const Spacer(),
                        ActionsMenuButton(
                          key: Key('noteMenu-${note.id}'),
                          iconSize: 20,
                          actions: noteMenuActions(context, ref, note),
                        ),
                      ],
                    ),
                    Text(
                      note.title.isEmpty ? l10n.noteUntitled : note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// „Új jegyzet” kártya.
class NewNoteCard extends ConsumerWidget {
  const NewNoteCard({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: noteCardWidth,
      height: noteCardHeight,
      child: OutlinedButton(
        key: const Key('noteNew'),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: scheme.outlineVariant),
          foregroundColor: scheme.onSurfaceVariant,
        ),
        onPressed: () => createNote(context, ref, projectId),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.note_add_outlined),
            const SizedBox(height: 6),
            Text(context.l10n.noteNew),
          ],
        ),
      ),
    );
  }
}

/// A jegyzetek elrendezése: széles képernyőn egymás mellett, több sorba
/// törve; telefonon egy vízszintesen görgethető sorban (carousel).
class NotesStrip extends StatelessWidget {
  const NotesStrip({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isWide(context)) {
      return Wrap(spacing: 10, runSpacing: 10, children: children);
    }
    return SizedBox(
      height: noteCardHeight,
      child: ListView.separated(
        key: const Key('noteCarousel'),
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}
