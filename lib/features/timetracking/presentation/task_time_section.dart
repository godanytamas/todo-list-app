import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../projects/application/projects_providers.dart';
import '../../sharing/presentation/member_label.dart';
import '../../tasks/application/tasks_providers.dart';
import '../application/time_providers.dart';
import '../domain/time_entry.dart';
import 'duration_format.dart';
import 'log_time_sheet.dart';

/// A feladat adatlapján: a ráfordított idő összesen, a bejegyzések és az
/// „Idő rögzítése” gomb. A bejegyzések azonnal mentődnek (a feladat
/// mentésétől függetlenül), és élőben frissülnek.
class TaskTimeSection extends ConsumerWidget {
  const TaskTimeSection({super.key, required this.taskId});

  final String taskId;

  /// Ennyi bejegyzés látszik alapból (a többi a „több” gombbal).
  static const visible = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final task = ref.watch(taskByIdProvider(taskId)).value;
    final me = ref.watch(currentUidProvider);
    final project = task == null || task.projectId.isEmpty
        ? null
        : ref.watch(projectProvider(task.projectId));
    final shared = (project?.members.length ?? 0) > 1;
    final entries = [...?task?.timeEntries]
      ..sort((a, b) {
        final d = b.day.compareTo(a.day);
        return d != 0 ? d : b.createdAt.compareTo(a.createdAt);
      });
    final total = task?.totalMinutes ?? 0;

    return Column(
      key: const Key('taskTimeSection'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  total == 0
                      ? l10n.timeSpent
                      : l10n.timeSpentTotal(formatMinutes(l10n, total)),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              TextButton.icon(
                key: const Key('taskLogTime'),
                onPressed: task == null
                    ? null
                    : () => unawaited(showLogTimeSheet(context, taskId)),
                icon: const Icon(Icons.more_time, size: 18),
                label: Text(l10n.timeLog),
              ),
            ],
          ),
        ),
        if (entries.isEmpty)
          Text(
            l10n.timeNone,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        _EntryList(
          entries: entries,
          builder: (e) => _EntryTile(
            key: Key('timeEntry-${e.id}'),
            entry: e,
            who: shared ? memberLabel(l10n, project, e.uid, me: me) : null,
            onDelete: e.uid == me
                ? () => unawaited(
                    ref.read(timeEntriesRepositoryProvider).remove(taskId, e),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// Az első néhány bejegyzés, a többi kinyitható.
class _EntryList extends StatefulWidget {
  const _EntryList({required this.entries, required this.builder});

  final List<TimeEntry> entries;
  final Widget Function(TimeEntry) builder;

  @override
  State<_EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<_EntryList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final list = widget.entries;
    final hidden = list.length - TaskTimeSection.visible;
    final shown = _all || hidden <= 0
        ? list
        : list.take(TaskTimeSection.visible);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in shown) widget.builder(e),
        if (!_all && hidden > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _all = true),
              child: Text('+$hidden'),
            ),
          ),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({super.key, required this.entry, this.who, this.onDelete});

  final TimeEntry entry;

  /// A rögzítő neve (csak megosztott projektben).
  final String? who;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final meta = [AppDates.friendly(entry.day, l10n), ?who].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              formatMinutes(l10n, entry.minutes),
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.note.isNotEmpty)
                  Text(entry.note, style: theme.textTheme.bodyMedium),
                Text(meta, style: muted),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: l10n.timeDeleteEntry,
              icon: const Icon(Icons.close, size: 18),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}
