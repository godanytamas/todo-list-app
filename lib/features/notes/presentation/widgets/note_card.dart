import 'dart:async';

import 'package:flutter/gestures.dart';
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

const noteCardWidth = 160.0;

/// Két soros címhez elég magas.
const noteCardHeight = 100.0;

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
                padding: const EdgeInsets.fromLTRB(14, 11, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        if (note.isPrivate) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: l10n.notePrivateHint,
                            child: Icon(
                              Icons.visibility_off_outlined,
                              key: Key('notePrivateIcon-${note.id}'),
                              size: 18,
                              color: color,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Legfeljebb két sor, a többi „…”.
                    Text(
                      note.title.isEmpty ? l10n.noteUntitled : note.title,
                      key: Key('noteTitle-${note.id}'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ),
            // A menü a jobb felső sarokban, a cím fölött (nem foglal
            // külön sort, így a kártya alig magasabb).
            PositionedDirectional(
              top: 0,
              end: 2,
              child: ActionsMenuButton(
                key: Key('noteMenu-${note.id}'),
                iconSize: 20,
                actions: noteMenuActions(context, ref, note),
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

/// A jegyzetek elrendezése: egy vízszintesen görgethető sávban. Széles
/// képernyőn (desktop, böngésző) túlcsordulás esetén a két szélén nyilak
/// léptetik a sávot, és egérrel is húzható.
class NotesStrip extends StatefulWidget {
  const NotesStrip({super.key, required this.children});

  final List<Widget> children;

  @override
  State<NotesStrip> createState() => _NotesStripState();
}

class _NotesStripState extends State<NotesStrip> {
  final _scroll = ScrollController();
  bool _canBack = false;
  bool _canForward = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_update);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_update)
      ..dispose();
    super.dispose();
  }

  void _update() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final back = p.pixels > p.minScrollExtent + 1;
    final forward = p.pixels < p.maxScrollExtent - 1;
    if (back != _canBack || forward != _canForward) {
      setState(() {
        _canBack = back;
        _canForward = forward;
      });
    }
  }

  /// Egy „oldalnyi” lépés (a látható szélesség nagy része).
  void _step(int dir) {
    final p = _scroll.position;
    final target = (p.pixels + dir * p.viewportDimension * 0.8).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
    unawaited(
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final arrows = Breakpoints.isWide(context);
    final list = NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        // Méretváltozáskor (új jegyzet, ablak átméretezése) is frissül.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _update();
        });
        return false;
      },
      child: ScrollConfiguration(
        // Egérrel és érintőpaddal is húzható.
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: PointerDeviceKind.values.toSet(),
          scrollbars: false,
        ),
        child: ListView.separated(
          key: const Key('noteCarousel'),
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          clipBehavior: arrows ? Clip.hardEdge : Clip.none,
          itemCount: widget.children.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) => widget.children[i],
        ),
      ),
    );
    if (!arrows) return SizedBox(height: noteCardHeight, child: list);
    Widget arrow(int dir, bool visible) => AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 150),
      child: IgnorePointer(
        ignoring: !visible,
        child: IconButton.filledTonal(
          key: Key(dir < 0 ? 'notesScrollBack' : 'notesScrollForward'),
          tooltip: dir < 0
              ? MaterialLocalizations.of(context).previousPageTooltip
              : MaterialLocalizations.of(context).nextPageTooltip,
          style: IconButton.styleFrom(
            elevation: 2,
            shadowColor: Colors.black26,
          ),
          icon: Icon(dir < 0 ? Icons.chevron_left : Icons.chevron_right),
          onPressed: visible ? () => _step(dir) : null,
        ),
      ),
    );
    return SizedBox(
      height: noteCardHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: list),
          PositionedDirectional(start: 4, child: arrow(-1, _canBack)),
          PositionedDirectional(end: 4, child: arrow(1, _canForward)),
        ],
      ),
    );
  }
}
