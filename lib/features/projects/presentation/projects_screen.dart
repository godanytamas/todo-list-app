import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_width.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../sharing/application/sharing_providers.dart';
import '../../sharing/presentation/widgets/invite_card.dart';
import '../application/project_stats.dart';
import '../../team/application/team_providers.dart';
import '../domain/project.dart';
import 'widgets/project_editor_dialog.dart';
import 'widgets/project_row.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../../core/theme/app_font_sizes.dart';

/// Projektek: lista a fontosabb adatokkal (jegyzetek, feladatok, utolsó
/// módosítás); az archiváltak alul, lenyitható szakaszban.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  bool _showArchived = false;

  Future<void> _create() async {
    final id = await createProjectFlow(context, ref);
    if (id == null || !mounted) return;
    context.go(AppRoutes.project(id));
  }

  @override
  Widget build(BuildContext context) {
    // A csapatválasztó szerint: személyes vagy egy csapat projektjei.
    final projects = ref.watch(scopedProjectsProvider);
    final scopeTeam = ref.watch(scopedTeamProvider);
    final stats = ref.watch(projectStatsProvider);
    final l10n = context.l10n;
    final wide = Breakpoints.isWide(context);
    final uid = ref.watch(currentUidProvider);
    final invites = ref.watch(myInvitesProvider).value ?? const [];
    final heading = Theme.of(context).textTheme.titleLarge?.copyWith(
      fontSize: AppFontSizes.pageTitle,
      fontWeight: FontWeight.w500,
    );
    Widget section(String text, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.only(top: 16, bottom: 12, left: 4),
      child: Text(text, style: heading),
    );

    final newButton = FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      key: const Key('projectsNew'),
      onPressed: _create,
      icon: const Icon(Icons.add, size: 18),
      label: Text(l10n.navNewProject),
    );

    Widget row(Project p) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ProjectRow(
        project: p,
        stats: stats[p.id] ?? const ProjectStats(),
        wide: wide,
        onTap: () => context.go(AppRoutes.project(p.id)),
        onSettings: () => context.go(AppRoutes.projectSettings(p.id)),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(scopeTeam?.name ?? l10n.navProjects),
        actions: appBarActions(),
      ),
      body: AsyncValueView(
        value: projects,
        data: (all) {
          final active = all
              .where(
                (p) => !p.archived && (scopeTeam != null || p.isOwner(uid)),
              )
              .toList();
          // A velem megosztott projektek külön szakaszban (csapat nézetben
          // a csapat minden projektje egy listában).
          final shared = scopeTeam != null
              ? const <Project>[]
              : all.where((p) => !p.archived && !p.isOwner(uid)).toList();
          final archived = all.where((p) => p.archived).toList();
          if (all.isEmpty && invites.isEmpty) {
            return EmptyState(
              icon: Icons.folder_open_outlined,
              title: l10n.projectsEmpty,
              message: l10n.projectsEmptyMessage,
              action: newButton,
            );
          }
          // Középen, fix szélességgel (mint a többi listaoldal).
          return PageGutterBuilder(
            builder: (context, gutter) => ListView(
              key: const Key('projectList'),
              padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 96),
              children: [
                // Az „Új projekt” gomb a lista fölött jobbra (mint a
                // jegyzeteknél), a lista jobb szélével egy vonalban.
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: newButton,
                  ),
                ),
                // A nekem szóló, még megválaszolatlan meghívók.
                if (invites.isNotEmpty) ...[
                  section(l10n.shareInvitesSection),
                  for (final i in invites)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InviteCard(invite: i),
                    ),
                ],
                if (invites.isNotEmpty || shared.isNotEmpty)
                  section(l10n.shareMyProjects),
                if (wide && active.isNotEmpty) const ProjectListHeader(),
                if (active.isEmpty) EmptyListText(l10n.projectsEmpty),
                for (final p in active) row(p),
                if (shared.isNotEmpty) ...[
                  section(
                    l10n.shareSharedWithMe,
                    key: const Key('sharedProjectsSection'),
                  ),
                  for (final p in shared) row(p),
                ],
                if (archived.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _ArchivedToggle(
                    count: archived.length,
                    expanded: _showArchived,
                    onTap: () => setState(() => _showArchived = !_showArchived),
                  ),
                  if (_showArchived) ...[
                    const SizedBox(height: 8),
                    for (final p in archived) row(p),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Az archivált projektek lenyitója a lista alján.
class _ArchivedToggle extends StatelessWidget {
  const _ArchivedToggle({
    required this.count,
    required this.expanded,
    required this.onTap,
  });

  final int count;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TextButton.icon(
      key: const Key('archivedProjectsToggle'),
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurfaceVariant,
        alignment: Alignment.centerLeft,
      ),
      onPressed: onTap,
      icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
      label: Text(context.l10n.projectsArchivedSection(count)),
    );
  }
}
