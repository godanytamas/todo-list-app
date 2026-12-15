import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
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
    final ok = await showAdaptiveForm<bool>(
      context,
      builder: (_) => _ArchiveConfirm(project: project, openTasks: open),
    );
    if (ok != true || !context.mounted) return false;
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

/// Archiválás megerősítése: a projekt nevét be kell gépelni.
class _ArchiveConfirm extends StatefulWidget {
  const _ArchiveConfirm({required this.project, required this.openTasks});

  final Project project;
  final int openTasks;

  @override
  State<_ArchiveConfirm> createState() => _ArchiveConfirmState();
}

class _ArchiveConfirmState extends State<_ArchiveConfirm> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _matches => _name.text.trim() == widget.project.name.trim();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AdaptiveForm(
      title: Text(l10n.projectArchiveTitle),
      content: SizedBox(
        width: 512,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                l10n.projectArchiveMessage(widget.project.name),
                if (widget.openTasks > 0)
                  l10n.projectArchiveOpenTasks(widget.openTasks),
              ].join('\n\n'),
            ),
            const SizedBox(height: 16),
            Text(l10n.projectArchiveTypeName(widget.project.name)),
            const SizedBox(height: 8),
            TextField(
              key: const Key('archiveConfirmName'),
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(hintText: widget.project.name),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_matches) Navigator.pop(context, true);
              },
            ),
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(64, AppTheme.buttonHeight),
          ),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('archiveConfirm'),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: _matches ? () => Navigator.pop(context, true) : null,
          child: Text(l10n.projectArchive),
        ),
      ],
    );
  }
}
