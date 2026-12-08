import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/dialogs.dart';
import '../../activity/application/activity_providers.dart';
import '../../activity/domain/activity_entry.dart';
import '../application/note_lock_providers.dart';
import '../application/notes_providers.dart';
import '../../projects/application/projects_providers.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/presentation/pro_gate.dart';
import '../../../core/providers/firebase_providers.dart';
import '../domain/project_note.dart';
import 'widgets/note_lock_ui.dart';

/// Új jegyzet: címet kér, majd megnyitja a jegyzetet.
Future<void> createNote(
  BuildContext context,
  WidgetRef ref,
  String projectId,
) async {
  final l10n = context.l10n;
  final title = await showTextInputDialog(
    context,
    title: l10n.noteNew,
    hint: l10n.noteTitleHint,
    confirmLabel: l10n.commonCreate,
  );
  if (title == null || !context.mounted) return;
  final id = ref
      .read(notesRepositoryProvider)
      .create(projectId: projectId, title: title);
  ref
      .read(activityRepositoryProvider)
      .log(projectId, ActivityAction.noteCreated, noteId: id, title: title);
  context.go(AppRoutes.note(projectId, id));
}

Future<void> renameNote(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note,
) async {
  final title = await showTextInputDialog(
    context,
    title: context.l10n.noteRenameTitle,
    initialValue: note.title,
  );
  if (title == null) return;
  unawaited(
    ref
        .read(notesRepositoryProvider)
        .rename(note.id, title, previous: note.title),
  );
  if (title != note.title) {
    ref
        .read(activityRepositoryProvider)
        .log(
          note.projectId,
          ActivityAction.noteRenamed,
          noteId: note.id,
          title: title,
          detail: note.title,
        );
  }
}

/// Archiválás (vagy [archived] = false esetén visszaállítás). Nem kér
/// megerősítést, hiszen visszavonható: az archívumból visszaállítható.
void setNoteArchived(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note, {
  required bool archived,
}) {
  final l10n = context.l10n;
  unawaited(ref.read(notesRepositoryProvider).setArchived(note.id, archived));
  ref
      .read(activityRepositoryProvider)
      .log(
        note.projectId,
        archived ? ActivityAction.noteArchived : ActivityAction.noteRestored,
        noteId: note.id,
        title: note.title,
      );
  showSnack(
    context,
    archived ? l10n.noteArchivedSnack : l10n.noteRestoredSnack,
  );
}

/// Végleges törlés megerősítés után. Igazat ad, ha törölte.
Future<bool> deleteNote(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note,
) async {
  final l10n = context.l10n;
  final ok = await showConfirmDialog(
    context,
    title: l10n.noteDeleteTitle,
    message: l10n.noteDeleteMessage(note.title),
    confirmLabel: l10n.commonDelete,
    cancelLabel: l10n.commonCancel,
  );
  if (!ok) return false;
  unawaited(ref.read(notesRepositoryProvider).delete(note.id));
  ref
      .read(activityRepositoryProvider)
      .log(
        note.projectId,
        ActivityAction.noteDeleted,
        noteId: note.id,
        title: note.title,
      );
  if (note.isLocked) {
    // A jegyzetkulcs se maradjon meg (eszközön, letétben).
    unawaited(ref.read(noteKeyStoreProvider).delete(note.id));
    unawaited(
      ref
          .read(noteResetServiceProvider)
          .escrow(note.id, null)
          .catchError((Object _) {}),
    );
  }
  return true;
}

/// Privát jegyzet közös projektben (Team csomag), vagy vissza közösre.
Future<void> toggleNotePrivate(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note,
) async {
  final l10n = context.l10n;
  // Privát jegyzet csak érvényes Team csomagú csapatprojektben.
  final project = ref.read(projectProvider(note.projectId));
  if (!note.isPrivate &&
      (!(project?.isTeamProject ?? false) ||
          !ref.read(projectOwnerLimitsProvider(note.projectId)).privateNotes)) {
    await showProRequired(context, l10n.notePrivateTeamOnly);
    return;
  }
  try {
    await ref.read(notesRepositoryProvider).setPrivate(note, !note.isPrivate);
    if (context.mounted && !note.isPrivate) {
      showSnack(context, l10n.notePrivateHint);
    }
  } catch (_) {
    if (context.mounted) showSnack(context, l10n.shareErrorGeneric);
  }
}

/// A jegyzet „…” menüjének műveletei. Zárolt (nem feloldott) jegyzeten
/// csak feloldás után lehet átnevezni, archiválni és a jelszót módosítani.
List<MenuAction> noteMenuActions(
  BuildContext context,
  WidgetRef ref,
  ProjectNote note, {
  VoidCallback? onDeleted,
  VoidCallback? onArchived,
}) {
  final l10n = context.l10n;
  final unlocked = ref.read(unlockedNotesProvider).contains(note.id);
  final closed = note.isLocked && !unlocked;
  final me = ref.read(currentUidProvider);
  final project = ref.read(projectProvider(note.projectId));
  // Privát jegyzet csak közös projektben értelmes, és csak a szerző
  // kapcsolhatja.
  final canPrivate =
      note.createdBy == me && (note.isPrivate || (project?.isShared ?? false));
  return [
    if (canPrivate && !closed)
      MenuAction(
        key: const Key('notePrivate'),
        icon: note.isPrivate
            ? Icons.group_outlined
            : Icons.visibility_off_outlined,
        label: note.isPrivate ? l10n.noteMakeShared : l10n.noteMakePrivate,
        onSelected: () => unawaited(toggleNotePrivate(context, ref, note)),
      ),
    if (!closed) ...[
      MenuAction(
        key: const Key('noteRename'),
        icon: Icons.edit_outlined,
        label: l10n.commonRename,
        onSelected: () => unawaited(renameNote(context, ref, note)),
      ),
      if (note.archived) ...[
        MenuAction(
          key: const Key('noteRestore'),
          icon: Icons.unarchive_outlined,
          label: l10n.noteRestore,
          onSelected: () =>
              setNoteArchived(context, ref, note, archived: false),
        ),
        MenuAction(
          key: const Key('noteDelete'),
          icon: Icons.delete_forever_outlined,
          label: l10n.noteDeleteForever,
          destructive: true,
          onSelected: () => unawaited(
            deleteNote(context, ref, note).then((ok) {
              if (ok) onDeleted?.call();
            }),
          ),
        ),
      ] else
        MenuAction(
          key: const Key('noteArchive'),
          icon: Icons.archive_outlined,
          label: l10n.noteArchive,
          onSelected: () {
            setNoteArchived(context, ref, note, archived: true);
            onArchived?.call();
          },
        ),
    ],
    if (!note.isLocked)
      MenuAction(
        key: const Key('noteSetPassword'),
        icon: Icons.lock_outline_rounded,
        label: l10n.noteSetPassword,
        onSelected: () => unawaited(setNotePassword(context, ref, note)),
      )
    else if (closed)
      MenuAction(
        key: const Key('noteOpen'),
        icon: Icons.lock_open_rounded,
        label: l10n.noteUnlock,
        onSelected: () => context.go(AppRoutes.note(note.projectId, note.id)),
      )
    else ...[
      MenuAction(
        key: const Key('noteChangePassword'),
        icon: Icons.password_rounded,
        label: l10n.noteChangePassword,
        onSelected: () => unawaited(setNotePassword(context, ref, note)),
      ),
      MenuAction(
        key: const Key('noteRemovePassword'),
        icon: Icons.no_encryption_outlined,
        label: l10n.noteRemovePassword,
        onSelected: () => unawaited(removeNotePassword(ref, note)),
      ),
      MenuAction(
        key: const Key('noteLockNow'),
        icon: Icons.lock_rounded,
        label: l10n.noteLockNow,
        onSelected: () => ref.read(noteKeysProvider.notifier).lock(note.id),
      ),
    ],
  ];
}
