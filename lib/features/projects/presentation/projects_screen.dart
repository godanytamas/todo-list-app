import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/actions_menu.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/empty_state.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../sharing/application/sharing_providers.dart';
import '../../sharing/presentation/widgets/invite_card.dart';
import '../../sharing/presentation/project_sharing_actions.dart';
import '../application/project_stats.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import 'widgets/project_archive.dart';
import 'widgets/project_editor_dialog.dart';
import 'widgets/project_row.dart';
import '../../goals/presentation/daily_goal_chip.dart';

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

  List<MenuAction> _actions(Project p, {required bool owner}) {
    final l10n = context.l10n;
    final settings = MenuAction(
      key: Key('projectSettings-${p.id}'),
      icon: Icons.group_outlined,
      label: l10n.projectSettings,
      onSelected: () => context.go(AppRoutes.projectSettings(p.id)),
    );
    if (!owner) {
      return [
        settings,
        MenuAction(
          key: Key('projectLeave-${p.id}'),
          icon: Icons.logout,
          label: l10n.shareLeave,
          destructive: true,
          onSelected: () => unawaited(leaveProjectFlow(context, ref, p)),
        ),
      ];
    }
    return [
      settings,
      if (p.archived)
        MenuAction(
          key: Key('projectRestore-${p.id}'),
          icon: Icons.unarchive_outlined,
          label: l10n.projectUnarchive,
          onSelected: () =>
              unawaited(setProjectArchived(context, ref, p, archived: false)),
        )
      else
        MenuAction(
          key: Key('projectArchive-${p.id}'),
          icon: Icons.archive_outlined,
          label: l10n.projectArchive,
          onSelected: () =>
              unawaited(setProjectArchived(context, ref, p, archived: true)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final projects = ref.watch(projectsProvider);
    final stats = ref.watch(projectStatsProvider);
    final l10n = context.l10n;
    final wide = Breakpoints.isWide(context);
    final uid = ref.watch(currentUidProvider);
    final invites = ref.watch(myInvitesProvider).value ?? const [];
    final heading = Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: 18, fontWeight: FontWeight.w500);
    Widget section(String text, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.only(top: 16, bottom: 12, left: 4),
      child: Text(text, style: heading),
    );

    Widget row(Project p) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ProjectRow(
        project: p,
        stats: stats[p.id] ?? const ProjectStats(),
        wide: wide,
        onTap: () => context.go(AppRoutes.project(p.id)),
        actions: _actions(p, owner: p.isOwner(uid)),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navProjects),
        actions: appBarActions(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: Text(l10n.navNewProject),
      ),
      body: AsyncValueView(
        value: projects,
        data: (all) {
          final active = all
              .where((p) => !p.archived && p.isOwner(uid))
              .toList();
          // A velem megosztott projektek külön szakaszban.
          final shared = all
              .where((p) => !p.archived && !p.isOwner(uid))
              .toList();
          final archived = all.where((p) => p.archived).toList();
          if (all.isEmpty && invites.isEmpty) {
            return EmptyState(
              icon: Icons.folder_open_outlined,
              title: l10n.projectsEmpty,
              message: l10n.projectsEmptyMessage,
            );
          }
          return ListView(
            key: const Key('projectList'),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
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
              if (active.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(l10n.projectsEmpty, textAlign: TextAlign.center),
                ),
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
