import 'package:lucide_icons_flutter/lucide_icons_600.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_font_sizes.dart';
import '../../../core/theme/app_theme.dart';

import '../../../core/widgets/count_badge.dart';
import '../../../core/widgets/symbol_icon.dart';

import '../../notifications/application/notifications_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_logo.dart';
import '../../projects/domain/project.dart';
import '../../search/application/task_search.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/project_detail_screen.dart';
import '../../projects/presentation/widgets/project_view.dart';
import '../../notes/application/notes_providers.dart';
import '../../releases/application/releases_providers.dart';
import '../../releases/domain/release.dart';
import '../../search/presentation/tag_cloud.dart';
import '../../projects/presentation/widgets/project_appearance.dart';
import '../../projects/presentation/widgets/project_editor_dialog.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../profile/application/user_profile.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../../core/widgets/desktop_window.dart';
import '../../projects/presentation/widgets/project_row.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/subscription.dart';
import '../../subscription/domain/tier.dart';
import '../../team/application/team_providers.dart';
import '../../team/domain/team.dart';

/// Oldalmenü.
///
/// Felül a logó és (ha csapattag vagyok) a nézetválasztó: saját projektek
/// vagy egy csapat projektjei. Alatta a fix menüpontok (keresés,
/// értesítések, időkimutatás). Ezek alatt:
/// * ha nincs projekt kiválasztva: a projektek listája;
/// * egy projektben: „← projekt neve” (vissza a projektekhez), a projekt
///   oldalai (összefoglaló, jegyzetek, feladatok, board, release-ek,
///   roadmap) és a projekt címkéi.
class AppSidebar extends ConsumerWidget {
  const AppSidebar({
    super.key,
    required this.location,
    this.tag,
    this.onNavigated,
  });

  final String location;

  /// Az aktuális címke szűrő (a cím `tag` paramétere), a projekt
  /// címkéinél kiemelve.
  final String? tag;

  /// Navigálás után hívódik (telefonon bezárja a fiókot).
  final VoidCallback? onNavigated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final teams = ref.watch(myTeamsProvider).value ?? const <Team>[];
    final scopeTeam = ref.watch(scopedTeamProvider);
    final ownTier = (ref.watch(subscriptionProvider).value ?? Subscription.none)
        .ownEffective;
    final unread = ref.watch(unreadNotificationsProvider);
    // A menü alján a bejelentkezett felhasználó neve (ha nincs, az e-mail).
    final user = ref.watch(authStateProvider).value;
    final profile = ref.watch(userProfileProvider).value ?? const UserProfile();
    final lang = Localizations.localeOf(context).languageCode;
    final userName =
        (profile.isEmpty
                ? (user?.displayName ?? '').trim()
                : profile.fullName(lang))
            .ifEmpty(user?.email ?? '');

    // Melyik projektben vagyunk (a feladat adatlapja a feladat projektjéhez
    // tartozik).
    var here = projectLocation(location);
    if (here == null && location.startsWith('/task/')) {
      final taskId = location.substring('/task/'.length);
      final task = ref.watch(taskByIdProvider(taskId)).value;
      if (task != null && task.projectId.isNotEmpty) {
        here = (projectId: task.projectId, section: ProjectSection.tasks);
      }
    }
    final project = here == null
        ? null
        : ref.watch(projectProvider(here.projectId));

    void go(String path) {
      onNavigated?.call();
      context.go(path);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Logó és név: pontosan AppBar magasságú, így egy szintben van a
        // tartalom fejlécével (projekt, jegyzet, beállítások címe). Az
        // asztali macOS appban ezek az ablak fejlécében vannak.
        if (DesktopWindow.hasTitleBar)
          const SizedBox(height: 8)
        else
          Container(
            height: kToolbarHeight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            margin: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const AppLogo(size: 32),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    l10n.appName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Saját tagság jelvénye (Free / Pro); a csapattagság külön
                // számít, ezért itt csak a saját előfizetés látszik.
                if (ownTier != Tier.team) ...[
                  const SizedBox(width: 8),
                  TierBadge(
                    key: const Key('navTierBadge'),
                    pro: ownTier == Tier.pro,
                    onTap: () => go(AppRoutes.settingsSubscription),
                  ),
                ],
              ],
            ),
          ),
        // Nézetválasztó: váltáskor az egész menü (és a tartalom) a
        // választott nézet projektjeire frissül.
        if (teams.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ScopePicker(
              key: ValueKey('scopePicker-${scopeTeam?.id ?? ''}'),
              teams: teams,
              selected: scopeTeam,
              onChanged: (id) {
                ref.read(projectScopeProvider.notifier).set(id);
                go(AppRoutes.projects);
              },
            ),
          ),
        _NavItem(
          icon: Icons.search,
          label: l10n.navSearch,
          selected: location == AppRoutes.searchPath,
          onTap: () => go(AppRoutes.searchPath),
        ),
        _NavItem(
          icon: Icons.notifications_none_rounded,
          selectedIcon: Icons.notifications_rounded,
          label: l10n.navNotifications,
          selected: location == AppRoutes.notifications,
          trailing: unread > 0
              ? CountBadge(
                  key: const Key('navBadge-notifications'),
                  count: unread,
                )
              : null,
          onTap: () => go(AppRoutes.notifications),
        ),
        _NavItem(
          icon: Icons.timer_outlined,
          selectedIcon: Icons.timer,
          label: l10n.navTimeReport,
          selected: location == AppRoutes.timeReport,
          onTap: () => go(AppRoutes.timeReport),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: project != null && here != null
              ? _ProjectMenu(
                  key: ValueKey('projectMenu-${project.id}'),
                  project: project,
                  section: here.section,
                  tag: tag,
                  go: go,
                )
              : _ProjectList(go: go),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: _NavItem(
            key: const Key('navUser'),
            icon: Icons.account_circle_outlined,
            selectedIcon: Icons.account_circle,
            label: userName.isEmpty ? l10n.navSettings : userName,
            selected: location.startsWith(AppRoutes.settings),
            onTap: () => go(AppRoutes.settings),
          ),
        ),
      ],
    );
  }
}

/// Nincs projekt kiválasztva: a választott nézet projektjei (személyes
/// nézetben alattuk a velem megosztottak).
class _ProjectList extends ConsumerWidget {
  const _ProjectList({required this.go});

  final void Function(String path) go;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final uid = ref.watch(currentUidProvider);
    final scopeTeam = ref.watch(scopedTeamProvider);
    final all = (ref.watch(scopedProjectsProvider).value ?? const [])
        .where((p) => !p.archived)
        .toList();
    // Személyes nézetben a saját projektek, alattuk külön a velem
    // megosztottak; csapat nézetben a csapat összes projektje.
    final projects = scopeTeam != null
        ? all
        : all.where((p) => p.isOwner(uid)).toList();
    final shared = scopeTeam != null
        ? const <Project>[]
        : all.where((p) => !p.isOwner(uid)).toList();
    final counts = ref.watch(openCountsProvider);

    Widget projectItem(Project p) => _NavItem(
      key: Key('navProject-${p.id}'),
      leading: ProjectAvatar(
        colorValue: p.colorValue,
        iconKey: p.iconKey,
        size: 26,
      ),
      label: p.name,
      labelSuffix: p.isShared
          ? (selected) => SharedProjectMark(
              key: Key('navShared-${p.id}'),
              size: 15,
              color: selected
                  ? Theme.of(context).colorScheme.onPrimary
                        .withValues(alpha: 0.75)
                  : null,
            )
          : null,
      trailing: (counts[p.id] ?? 0) > 0
          ? CountBadge(key: Key('navBadge-${p.id}'), count: counts[p.id]!)
          : null,
      selected: false,
      onTap: () => go(AppRoutes.project(p.id)),
    );

    Future<void> newProject() async {
      go(AppRoutes.projects);
      final id = await createProjectFlow(context, ref);
      if (id != null && context.mounted) context.go(AppRoutes.project(id));
    }

    return ListView(
      key: const Key('sidebarProjectList'),
      padding: EdgeInsets.zero,
      children: [
        _ProjectsHeader(
          label: scopeTeam?.name ?? l10n.navProjects,
          action: IconButton(
            key: const Key('navNewProject'),
            tooltip: l10n.navNewProject,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add, size: 20),
            onPressed: newProject,
          ),
        ),
        if (projects.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Text(
              l10n.navNoProjects,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final p in projects) projectItem(p),
        if (shared.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            key: const Key('sidebarSharedSection'),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _SectionHeader(
              label: l10n.shareSharedWithMe,
              selected: false,
            ),
          ),
          for (final p in shared) projectItem(p),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Egy projekt menüje: „← projekt neve”, a projekt oldalai és címkéi.
class _ProjectMenu extends ConsumerWidget {
  const _ProjectMenu({
    super.key,
    required this.project,
    required this.section,
    required this.tag,
    required this.go,
  });

  final Project project;

  /// A kiemelt oldal (null: pl. a projekt beállításai).
  final ProjectSection? section;
  final String? tag;
  final void Function(String path) go;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final id = project.id;
    final wide = Breakpoints.isWide(context);
    final releasesOn = ref.watch(releasesEnabledProvider(id));
    final open = ref.watch(openCountsProvider)[id] ?? 0;
    final notes = (ref.watch(projectNotesProvider(id)).value ?? const [])
        .where((n) => !n.archived)
        .length;
    // Release-ek: a tervezett és folyamatban lévők (a roadmapen ugyanezek).
    final releases = (ref.watch(projectReleasesProvider(id)).value ?? const [])
        .where((r) => r.status != ReleaseStatus.released)
        .length;
    Widget? badge(String name, int count) => count > 0
        ? CountBadge(key: Key('navBadge-$name-$id'), count: count)
        : null;
    final tags = TaskSearch.tagUsage(
      ref.watch(projectTasksProvider(id)).value ?? const [],
    );
    // Telefonon nincs board: ott a lista jelenik meg (és az a kiemelt).
    final current = section == ProjectSection.board && !wide
        ? ProjectSection.tasks
        : section;

    Widget item(
      ProjectSection s,
      IconData? icon,
      IconData? selectedIcon, {
      Widget? trailing,
      (String, String)? symbol,
    }) => _NavItem(
      key: Key('navSection-${s.name}'),
      icon: icon,
      selectedIcon: selectedIcon,
      symbol: symbol,
      label: projectSectionLabel(l10n, s),
      selected: current == s && (tag == null || !_filterable(s)),
      trailing: s.isPro && !releasesOn
          ? const Icon(Icons.lock_outline, size: 16)
          : trailing,
      onTap: () => go(AppRoutes.projectSection(id, s)),
    );

    // A címkére kattintva a feladatok (board-on a board) erre a címkére
    // szűrve; a kiemelt címkére újra kattintva a szűrés megszűnik.
    final tagTarget = current == ProjectSection.board
        ? ProjectSection.board
        : ProjectSection.tasks;

    return ListView(
      key: const Key('sidebarProjectMenu'),
      padding: EdgeInsets.zero,
      children: [
        // A PROJEKTEK cím projektben is marad, de „+” nélkül.
        _ProjectsHeader(
          label: ref.watch(scopedTeamProvider)?.name ?? l10n.navProjects,
        ),
        _ProjectHeader(project: project, onBack: () => go(AppRoutes.projects)),
        const SizedBox(height: 4),
        item(
          ProjectSection.summary,
          null,
          null,
          symbol: (AppSymbols.teamDashboard, AppSymbols.teamDashboardFilled),
        ),
        item(
          ProjectSection.notes,
          Icons.sticky_note_2_outlined,
          Icons.sticky_note_2,
          trailing: badge('notes', notes),
        ),
        item(
          ProjectSection.tasks,
          Icons.check_circle_outline,
          Icons.check_circle,
          trailing: open > 0
              ? CountBadge(key: Key('navBadge-$id'), count: open)
              : null,
        ),
        if (wide)
          item(
            ProjectSection.board,
            Icons.view_column_outlined,
            Icons.view_column,
          ),
        item(
          ProjectSection.releases,
          Icons.rocket_launch_outlined,
          Icons.rocket_launch,
          trailing: badge('releases', releases),
        ),
        item(
          ProjectSection.roadmap,
          Icons.timeline_outlined,
          Icons.timeline,
          trailing: badge('roadmap', releases),
        ),
        // A projekt címkéi: nem menüpont, hanem gyűjtő (szűrők).
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _SectionHeader(label: l10n.navTags, selected: tag != null),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 16, 8),
            child: TagCloud(
              key: const Key('sidebarTagCloud'),
              tags: tags,
              selected: tag,
              dense: true,
              onTap: (t) => go(
                AppRoutes.projectSection(
                  id,
                  tagTarget,
                  tag: t == tag ? null : t,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  static bool _filterable(ProjectSection s) =>
      s == ProjectSection.tasks || s == ProjectSection.board;
}

/// „← projekt neve”: vissza a projektek listájához.
class _ProjectHeader extends StatelessWidget {
  const _ProjectHeader({required this.project, required this.onBack});

  final Project project;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Tooltip(
        message: context.l10n.navBackToProjects,
        child: InkWell(
          key: const Key('navProjectBack'),
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          onTap: onBack,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: scheme.onSurface,
                ),
                const SizedBox(width: 8),
                ProjectAvatar(
                  colorValue: project.colorValue,
                  iconKey: project.iconKey,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    project.name,
                    key: const Key('navProjectName'),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: AppFontSizes.navProjectHeader,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (project.isShared) ...[
                  const SizedBox(width: 6),
                  const SharedProjectMark(size: 15),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Szekciócím az oldalmenüben (pl. PROJEKTEK, CÍMKÉK): csak cím, nem gomb.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A PROJEKTEK (vagy a csapat neve) cím: nem gomb, mindig szürke;
/// mellette opcionálisan egy gomb (új projekt). Gomb nélkül is ugyanolyan
/// magas, így a menü nem ugrik a projektlista és a projekt menü között.
class _ProjectsHeader extends StatelessWidget {
  const _ProjectsHeader({required this.label, this.action});

  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('sidebarProjectsHeader'),
    padding: const EdgeInsets.only(left: 12, right: 8),
    child: SizedBox(
      height: 40,
      child: Row(
        children: [
          Expanded(child: _SectionHeader(label: label, selected: false)),
          ?action,
        ],
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    this.icon,
    this.selectedIcon,
    this.leading,
    this.symbol,
    required this.label,
    this.labelSuffix,
    this.trailing,
    required this.selected,
    required this.onTap,
  });

  /// A név után közvetlenül megjelenő kis jel (pl. megosztott projekt).
  final Widget Function(bool selected)? labelSuffix;

  final IconData? icon;
  final IconData? selectedIcon;
  final Widget? leading;

  /// Material Symbols ikon (körvonalas, kiválasztva kitöltött) az [icon]
  /// helyett.
  final (String, String)? symbol;
  final String label;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A kiválasztott elem teli, brand színű kiemelés.
    final light = Theme.of(context).brightness == Brightness.light;
    final fg = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    final labelColor = scheme.onSurface;
    return Padding(
      // A menüpontok között nincs térköz.
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: selected
            ? (light ? AppColors.navSelectedLight : AppColors.navSelectedDark)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                leading ??
                    (symbol != null
                        ? SymbolIcon(
                            selected ? symbol!.$2 : symbol!.$1,
                            size: 18,
                            color: fg,
                          )
                        : Icon(
                            selected ? (selectedIcon ?? icon) : icon,
                            size: 18,
                            color: fg,
                          )),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: labelColor,
                            fontSize: AppFontSizes.navItem,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (labelSuffix != null) ...[
                        const SizedBox(width: 6),
                        labelSuffix!(selected),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  // A jelvény a teli háttéren is olvasható maradjon.
                  if (selected)
                    Theme(data: Theme.of(context), child: trailing!)
                  else
                    trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Free / Pro jelvény a logó melletti név után; a tagság oldalára visz.
/// Saját előfizetés jelvénye (Free / Pro); koppintásra az előfizetés oldal.
class TierBadge extends StatelessWidget {
  const TierBadge({super.key, required this.pro, required this.onTap});

  final bool pro;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    return Material(
      color: pro ? scheme.primary : scheme.surfaceContainerHighest,
      shape: StadiumBorder(
        side: pro ? BorderSide.none : BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (pro) ...[
                Icon(
                  LucideIcons600.crown,
                  key: const Key('navTierCrown'),
                  size: 13,
                  color: scheme.onPrimary,
                ),
                const SizedBox(width: 3),
              ],
              Text(
                pro ? l10n.tierBadgePro : l10n.tierBadgeFree,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: pro ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nézetválasztó (saját projektek / egy csapat projektjei). Ugyanolyan
/// széles és ugyanúgy tagolt, mint a fölötte lévő menüpontok: az ikon és a
/// szöveg azok ikonjaival és szövegével egy vonalban van.
class _ScopePicker extends StatelessWidget {
  const _ScopePicker({
    super.key,
    required this.teams,
    required this.selected,
    required this.onChanged,
  });

  final List<Team> teams;
  final Team? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    Widget button(VoidCallback onPressed) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        // Mint a többi választó: keret nélküli, szürke kitöltés.
        color:
            Theme.of(context).inputDecorationTheme.fillColor ??
            scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
        child: InkWell(
          key: const Key('scopePickerButton'),
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          onTap: onPressed,
          child: Padding(
            // Ugyanakkora, mint egy menüpont (ikon és szöveg egy vonalban).
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Icon(
                  selected == null ? Icons.person_outline : Icons.groups,
                  size: 22,
                  color: scheme.onSurface,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    selected?.name ?? l10n.navScopePersonal,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: AppFontSizes.navItem,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (Breakpoints.isWide(context)) {
      // Széles nézetben ugyanaz a Material lenyíló, mint a többi
      // választónál (AdaptiveDropdown).
      final theme = Theme.of(context);
      final textStyle = theme.textTheme.bodyMedium?.copyWith(
        color: scheme.onSurface,
        fontSize: AppFontSizes.navItem,
      );
      Widget option(IconData icon, String label) => Row(
        children: [
          Icon(icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      );
      final names = [
        l10n.navScopePersonal,
        l10n.navScopeTeams,
        for (final t in teams) t.name,
      ];
      // alignedDropdown: a lenyíló menü pontosan a gomb szélességét kapja
      // (különben a Flutter 16/24 px-lel szélesebbre nyitja).
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: ButtonTheme(
          alignedDropdown: true,
          child: DropdownButtonFormField<String>(
            key: const Key('scopePickerButton'),
            initialValue: selected?.id ?? '',
            isExpanded: true,
            isDense: true,
            style: textStyle,
            // A menü a lenyíló teljes szélességét kapja: az ikon és a belső
            // térköz ezért nem a mezőé, hanem a gomb tartalmáé.
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
            selectedItemBuilder: (context) => [
              for (final n in names)
                // Az igazított gomb már ad belső térközt; így az ikon a
                // menüpontok ikonjaival egy vonalban van.
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Row(
                    children: [
                      Icon(
                        selected == null ? Icons.person_outline : Icons.groups,
                        size: 22,
                        color: scheme.onSurface,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(n, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
            ],
            items: [
              DropdownMenuItem(
                key: const Key('scopeOption-personal'),
                value: '',
                child: option(Icons.person_outline, l10n.navScopePersonal),
              ),
              // Csoportcím: a Saját projektek alatt a csapatok következnek.
              DropdownMenuItem(
                value: _teamsHeader,
                enabled: false,
                child: _MenuHeader(label: l10n.navScopeTeams, dense: true),
              ),
              for (final t in teams)
                DropdownMenuItem(
                  key: Key('scopeOption-${t.id}'),
                  value: t.id,
                  child: option(Icons.groups_outlined, t.name),
                ),
            ],
            onChanged: (v) {
              if (v == null || v == _teamsHeader) return;
              onChanged(v.isEmpty ? null : v);
            },
          ),
        ),
      );
    }
    return button(() => _openSheet(context));
  }

  Future<void> _openSheet(BuildContext context) {
    final l10n = context.l10n;
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) {
        Widget tile(
          Key key,
          IconData icon,
          String label,
          bool checked,
          String? id,
        ) => ListTile(
          key: key,
          leading: Icon(icon),
          title: Text(label, overflow: TextOverflow.ellipsis),
          trailing: checked ? const Icon(Icons.check) : null,
          onTap: () {
            Navigator.pop(sheet);
            onChanged(id);
          },
        );
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              tile(
                const Key('scopeOption-personal'),
                Icons.person_outline,
                l10n.navScopePersonal,
                selected == null,
                null,
              ),
              const Divider(),
              _MenuHeader(label: l10n.navScopeTeams),
              for (final t in teams)
                tile(
                  Key('scopeOption-${t.id}'),
                  Icons.groups_outlined,
                  t.name,
                  selected?.id == t.id,
                  t.id,
                ),
            ],
          ),
        );
      },
    );
  }
}

const _teamsHeader = '__teams__';

/// Csoportcím a nézetválasztó listájában (CSAPATOK).
class _MenuHeader extends StatelessWidget {
  const _MenuHeader({required this.label, this.dense = false});

  final String label;

  /// A lenyíló menüben a sor saját térközt ad, ott nem kell behúzás.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: dense
          ? const EdgeInsets.only(top: 8)
          : const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
