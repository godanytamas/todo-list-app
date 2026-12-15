import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/empty_state.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/page_width.dart';
import '../../../notes/application/notes_providers.dart';
import '../../../notes/presentation/widgets/note_card.dart';
import '../../../releases/application/releases_providers.dart';
import '../../../releases/domain/release.dart';
import '../../../releases/presentation/widgets/release_ui.dart';
import '../../../tasks/application/task_sorting.dart';
import '../../../tasks/application/tasks_providers.dart';
import '../../../tasks/presentation/widgets/task_tile.dart';
import '../../domain/project.dart';
import '../project_detail_screen.dart';
import 'project_notes_view.dart';
import 'project_view.dart';

/// A projekt összefoglalója (a projekt kiválasztásakor ez nyílik meg):
/// számok, az aktuális release, a következő feladatok és a legutóbbi
/// jegyzetek.
class ProjectSummaryView extends ConsumerWidget {
  const ProjectSummaryView({super.key, required this.project});

  final Project project;

  /// Ennyi feladat / jegyzet látszik egy szakaszban.
  static const maxTasks = 5;
  static const maxNotes = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final id = project.id;
    final color = Color(project.colorValue);
    final tasks = ref.watch(projectTasksProvider(id)).value ?? const [];
    final open = tasks.where((t) => !t.isDone).toList()
      ..sort(TaskSorting.compareIgnoringDone);
    final doneCount = tasks.length - open.length;
    final notes = ProjectNotesView.sorted(
      ref.watch(projectNotesProvider(id)).value ?? const [],
    );
    // Az aktuális release: a folyamatban lévő, különben a legközelebbi
    // tervezett (csak fizetős projektben).
    final releases = ref.watch(releasesEnabledProvider(id))
        ? ((ref.watch(projectReleasesProvider(id)).value ?? const <Release>[])
              .where((r) => !r.isReleased)
              .toList()
            ..sort((a, b) {
              // Elöl a kiadásra kész, majd a folyamatban lévő.
              int rank(Release r) => switch (r.status) {
                ReleaseStatus.readyToRelease => 0,
                ReleaseStatus.inProgress => 1,
                _ => 2,
              };
              final ia = rank(a);
              final ib = rank(b);
              return ia != ib ? ia - ib : Release.compare(a, b);
            }))
        : const <Release>[];
    final current = releases.firstOrNull;

    void go(ProjectSection s) => context.go(AppRoutes.projectSection(id, s));

    // A feladatok a megfelelő fülön: nyitottak vagy nemrég lezártak.
    void openTasks({required bool done}) {
      ref.read(projectDoneTabProvider.notifier).set(id, done);
      go(ProjectSection.tasks);
    }

    // Szakaszcím: ugyanaz a stílus, mint a többi listaoldalon (pl. az
    // időkimutatásban).
    Widget heading(String text, {VoidCallback? onAll, Key? key}) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 0, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.labelLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (onAll != null)
            TextButton(
              key: key,
              onPressed: onAll,
              child: Text(l10n.summaryShowAll),
            ),
        ],
      ),
    );

    return PageGutterBuilder(
      builder: (context, gutter) => ListView(
        key: const Key('projectSummary'),
        padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 96),
        children: [
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatTile(
                key: const Key('summaryOpen'),
                value: open.length,
                label: l10n.summaryOpenTasks,
                icon: Icons.radio_button_unchecked,
                color: color,
                onTap: () => openTasks(done: false),
              ),
              _StatTile(
                key: const Key('summaryDone'),
                value: doneCount,
                label: l10n.summaryDoneTasks,
                icon: Icons.task_alt,
                color: color,
                onTap: () => openTasks(done: true),
              ),
              _StatTile(
                key: const Key('summaryNotes'),
                value: notes.length,
                label: l10n.summaryNotes,
                icon: noteIcon,
                color: color,
                onTap: () => go(ProjectSection.notes),
              ),
            ],
          ),
          if (current != null) ...[
            heading(
              l10n.summaryActiveRelease,
              onAll: () => go(ProjectSection.releases),
            ),
            _ReleaseCard(
              release: current,
              color: color,
              progress: ReleaseProgress.of(current.id, tasks),
            ),
          ],
          heading(
            l10n.summaryUpNext,
            key: const Key('summaryAllTasks'),
            onAll: () => openTasks(done: false),
          ),
          if (open.isEmpty)
            EmptyListText(
              l10n.summaryNoOpenTasks,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          for (final t in open.take(maxTasks))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TaskTile(key: ValueKey(t.id), task: t, showState: true),
            ),
          if (notes.isNotEmpty) ...[
            heading(
              l10n.summaryRecentNotes,
              key: const Key('summaryAllNotes'),
              onAll: () => go(ProjectSection.notes),
            ),
            for (final n in notes.take(maxNotes))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: NoteRow(
                  note: n,
                  color: color,
                  showMenu: false,
                  dateBelow: true,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final int value;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 160,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: AppTheme.cardHover(context),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(height: 8),
                Text(
                  '$value',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: AppFontSizes.summaryStatValue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: AppFontSizes.summaryStatLabel,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Az aktuális release: név, haladás.
class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({
    required this.release,
    required this.color,
    required this.progress,
  });

  final Release release;
  final Color color;
  final ReleaseProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Ugyanolyan kártya (háttér, hover), mint a feladatoké.
    return Card(
      key: Key('summaryRelease-${release.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        hoverColor: AppTheme.cardHover(context),
        onTap: () => openRelease(context, release),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.rocket_launch_outlined, size: 18, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      release.name,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: AppFontSizes.releaseTitle,
                      ),
                    ),
                  ),
                  Text(
                    '${progress.done}/${progress.total}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: AppFontSizes.releaseMeta,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ReleaseProgressBar(progress: progress),
            ],
          ),
        ),
      ),
    );
  }
}
