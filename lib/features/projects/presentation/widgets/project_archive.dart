import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../application/project_stats.dart';
import '../../application/projects_providers.dart';
import '../../domain/project.dart';

/// Projekt archiválása megerősítéssel (nyitott feladatok esetén
/// figyelmeztetéssel), vagy visszaállítása. Igazat ad, ha megtörtént.
Future<bool> setProjectArchived(
  BuildContext context,
  WidgetRef ref,
  Project project, {
  required bool archived,
}) async {
  final l10n = context.l10n;
  if (archived) {
    final open = ref.read(projectStatsProvider)[project.id]?.openTasks ?? 0;
    final ok = await showConfirmDialog(
      context,
      title: l10n.projectArchiveTitle,
      message: [
        l10n.projectArchiveMessage(project.name),
        if (open > 0) l10n.projectArchiveOpenTasks(open),
      ].join('\n\n'),
      confirmLabel: l10n.projectArchive,
      cancelLabel: l10n.commonCancel,
      destructive: open > 0,
    );
    if (!ok || !context.mounted) return false;
  }
  unawaited(
    ref.read(projectsRepositoryProvider).setArchived(project.id, archived),
  );
  showSnack(
    context,
    archived ? l10n.projectArchivedSnack : l10n.projectRestoredSnack,
  );
  return true;
}
