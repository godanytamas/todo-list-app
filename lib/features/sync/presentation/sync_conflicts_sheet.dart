import 'dart:async';

import 'package:firebase_kit/firebase_kit.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../releases/application/releases_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/presentation/widgets/note_card.dart' show noteIcon;
import '../../projects/application/projects_providers.dart';
import '../../sharing/presentation/member_label.dart';
import '../../tasks/data/task_sync.dart';
import '../../tasks/domain/todo_task.dart';
import '../application/sync_conflicts.dart';
import '../domain/sync_journal.dart';
import 'sync_value_text.dart';

/// Az ütköző módosítások áttekintése (telefonon alsó lap, széles
/// képernyőn párbeszédablak): mindegyiknél a saját és a jelenlegi
/// változat, és a döntés.
Future<void> showSyncConflictsSheet(BuildContext context) =>
    showAdaptiveForm<void>(
      context,
      builder: (context) => AdaptiveForm(
        title: Text(context.l10n.syncConflictsTitle),
        content: const _ConflictList(),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(64, AppTheme.buttonHeight),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.commonOk),
          ),
        ],
      ),
    );

class _ConflictList extends ConsumerWidget {
  const _ConflictList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final conflicts = ref.watch(syncConflictsProvider);
    final theme = Theme.of(context);
    if (conflicts.isEmpty) {
      return Text(l10n.syncConflictNone, style: theme.textTheme.bodyMedium);
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l10n.syncConflictsIntro, style: theme.textTheme.bodyMedium),
          for (final c in conflicts) _ConflictCard(conflict: c),
        ],
      ),
    );
  }
}

class _ConflictCard extends ConsumerWidget {
  const _ConflictCard({required this.conflict});

  final SyncConflict conflict;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = conflict;
    final project = c.projectId.isEmpty
        ? null
        : ref.watch(projectProvider(c.projectId));
    final me = ref.watch(currentUidProvider);
    String value(String encoded) => syncValueText(
      l10n,
      collection: c.collection,
      group: c.group,
      value: FieldSync.decode(encoded),
      project: project,
      me: me,
      releaseNames: ref.watch(releaseNamesProvider),
    );
    final isNote = c.collection == NotesRepository.syncCollection;

    void decide(bool keepMine) {
      final notifier = ref.read(syncConflictsProvider.notifier);
      unawaited(notifier.resolve(c, keepMine: keepMine));
      if (ref.read(syncConflictsProvider).isEmpty) Navigator.maybePop(context);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                Icon(
                  isNote ? noteIcon : Icons.check_box_outlined,
                  size: 18,
                  color: scheme.primary,
                ),
                Expanded(
                  child: Text(
                    '${c.title.isEmpty ? l10n.syncValueEmpty : c.title}'
                    ' · ${syncGroupLabel(l10n, c.collection, c.group)}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            Text(
              l10n.syncConflictBy(memberLabel(l10n, project, c.byUid, me: me)),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            SyncValueBox(label: l10n.syncConflictMine, text: value(c.mine)),
            SyncValueBox(
              label: l10n.syncConflictTheirs,
              text: value(c.theirs),
              highlighted: true,
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: () => decide(false),
                  child: Text(l10n.syncConflictKeepTheirs),
                ),
                FilledButton.tonal(
                  onPressed: () => decide(true),
                  child: Text(l10n.syncConflictKeepMine),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Egy változat címkével (ütközés megjelenítéséhez).
class SyncValueBox extends StatelessWidget {
  const SyncValueBox({
    super.key,
    required this.label,
    required this.text,
    this.highlighted = false,
  });

  final String label;
  final String text;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highlighted ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Text(text, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Mentés előtt: a feladat [groups] részeit közben más is módosította.
/// Igaz: a saját változat mentése; hamis: az övé marad; null: mégse.
Future<bool?> showSaveConflictSheet(
  BuildContext context, {
  required TodoTask current,
  required TodoTask mine,
  required Set<String> groups,
}) => showAdaptiveForm<bool>(
  context,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l10n = context.l10n;
      final theme = Theme.of(context);
      final project = current.projectId.isEmpty
          ? null
          : ref.watch(projectProvider(current.projectId));
      final me = ref.watch(currentUidProvider);
      final by = current.updatedBy;
      final name = by == null
          ? l10n.shareUnknownMember
          : memberLabel(l10n, project, by, me: me);
      final theirs = TaskSync.groups(current);
      final ours = TaskSync.groups(mine);
      String value(String group, Object? v) => syncValueText(
        l10n,
        collection: TaskSync.collection,
        group: group,
        value: v,
        project: project,
        me: me,
        releaseNames: ref.watch(releaseNamesProvider),
      );
      return AdaptiveForm(
        title: Text(l10n.syncSaveConflictTitle),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                l10n.syncSaveConflictMessage(name),
                style: theme.textTheme.bodyMedium,
              ),
              for (final g in groups) ...[
                const SizedBox(height: 4),
                Text(
                  syncGroupLabel(l10n, TaskSync.collection, g),
                  style: theme.textTheme.titleSmall,
                ),
                SyncValueBox(
                  label: l10n.syncConflictMine,
                  text: value(g, ours[g]),
                ),
                SyncValueBox(
                  label: l10n.syncConflictTheirs,
                  text: value(g, theirs[g]),
                  highlighted: true,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(64, AppTheme.buttonHeight),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.syncSaveKeepTheirs),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.syncSaveKeepMine),
          ),
        ],
      );
    },
  ),
);
