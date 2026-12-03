import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/dialogs.dart';
import '../../projects/domain/project.dart';
import '../application/sharing_providers.dart';
import '../domain/project_invite.dart';
import 'sharing_messages.dart';

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        persist: false,
        content: Text(text),
      ),
    );
}

/// Kilépés egy velem megosztott projektből (megerősítés után). Igazat ad,
/// ha sikerült.
///
/// A kilépés alatt [onBusy] kap jelzést (pl. a gomb helyén töltésjelző);
/// ha nincs megadva (menüből indítva), alul sáv mutatja a folyamatot.
Future<bool> leaveProjectFlow(
  BuildContext context,
  WidgetRef ref,
  Project project, {
  ValueChanged<bool>? onBusy,
}) async {
  final l10n = context.l10n;
  final ok = await showConfirmDialog(
    context,
    title: l10n.shareLeaveTitle,
    message: l10n.shareLeaveMessage(project.name),
    confirmLabel: l10n.shareLeave,
  );
  if (!ok || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  if (onBusy != null) {
    onBusy(true);
  } else {
    final primary = Theme.of(context).colorScheme.primary;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: const Key('projectLeaving'),
          duration: const Duration(minutes: 1),
          persist: false,
          content: Row(
            children: [
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(l10n.shareLeaving(project.name))),
            ],
          ),
        ),
      );
  }
  try {
    await ref.read(sharingRepositoryProvider).leave(project.id);
  } on SharingException catch (e) {
    onBusy?.call(false);
    if (context.mounted) {
      _snack(context, sharingErrorText(e, l10n));
    } else {
      messenger.hideCurrentSnackBar();
    }
    return false;
  }
  onBusy?.call(false);
  if (!context.mounted) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(persist: false, content: Text(l10n.shareLeft(project.name))),
      );
    return true;
  }
  if (context.mounted) {
    _snack(context, l10n.shareLeft(project.name));
    context.go(AppRoutes.projects);
  }
  return true;
}

/// Meghívó elfogadása vagy elutasítása (a listából, oldalváltás nélkül).
Future<void> respondToInviteFlow(
  BuildContext context,
  WidgetRef ref,
  ProjectInvite invite, {
  required bool accept,
}) async {
  final l10n = context.l10n;
  try {
    final projectId = await ref
        .read(sharingRepositoryProvider)
        .respond(invite.id, accept: accept);
    if (!context.mounted) return;
    if (projectId != null) context.go(AppRoutes.project(projectId));
  } on SharingException catch (e) {
    if (context.mounted) _snack(context, sharingErrorText(e, l10n));
  }
}
