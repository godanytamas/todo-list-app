import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_font_sizes.dart';
import '../../../core/theme/app_theme.dart';

import '../../../core/widgets/count_badge.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_logo.dart';
import '../../projects/domain/project.dart';
import '../../search/application/search_providers.dart';
import '../../search/presentation/tag_cloud.dart';
import '../../projects/presentation/widgets/project_appearance.dart';
import '../../projects/presentation/widgets/project_editor_dialog.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../profile/application/user_profile.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../projects/presentation/widgets/project_row.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/subscription.dart';
import '../../subscription/domain/tier.dart';
import '../../team/application/team_providers.dart';
import '../../team/domain/team.dart';

/// Oldalmenü: logó, Főoldal, Projektek (a projektjeimmel), Beállítások.
class AppSidebar extends ConsumerWidget {
  const AppSidebar({super.key, required this.location, this.onNavigated});

  final String location;

  /// Navigálás után hívódik (telefonon bezárja a fiókot).
  final VoidCallback? onNavigated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final uid = ref.watch(currentUidProvider);
    // Egyszerre vagy a személyes projektek, vagy egy csapat projektjei
    // látszanak (csapatválasztó).
    final teams = ref.watch(myTeamsProvider).value ?? const <Team>[];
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
    final ownTier = (ref.watch(subscriptionProvider).value ?? Subscription.none)
        .ownEffective;
    final counts = ref.watch(openCountsProvider);
    final tags = ref.watch(tagUsageProvider);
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

    void go(String path) {
      onNavigated?.call();
      context.go(path);
    }

    Widget projectItem(Project p) => _NavItem(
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
      selected:
          location == AppRoutes.project(p.id) ||
          location.startsWith('${AppRoutes.project(p.id)}/'),
      onTap: () => go(AppRoutes.project(p.id)),
    );

    Future<void> newProject() async {
      onNavigated?.call();
      final id = await createProjectFlow(context, ref);
      if (id != null && context.mounted) context.go(AppRoutes.project(id));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Logó és név: pontosan AppBar magasságú, így egy szintben van a
        // tartalom fejlécével (projekt, jegyzet, beállítások címe).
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
                _TierBadge(
                  key: const Key('navTierBadge'),
                  pro: ownTier == Tier.pro,
                  onTap: () => go(AppRoutes.settingsSubscription),
                ),
              ],
            ],
          ),
        ),
        _NavItem(
          icon: Icons.wb_sunny_outlined,
          selectedIcon: Icons.wb_sunny,
          label: l10n.navHome,
          selected: location == AppRoutes.home,
          onTap: () => go(AppRoutes.home),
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
          icon: Icons.task_alt,
          label: l10n.navRecentlyDone,
          selected: location == AppRoutes.recentlyDone,
          onTap: () => go(AppRoutes.recentlyDone),
        ),
        _NavItem(
          icon: Icons.timer_outlined,
          selectedIcon: Icons.timer,
          label: l10n.navTimeReport,
          selected: location == AppRoutes.timeReport,
          onTap: () => go(AppRoutes.timeReport),
        ),
        const SizedBox(height: 16),
        if (teams.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ScopePicker(
              key: ValueKey('scopePicker-${scopeTeam?.id ?? ''}'),
              teams: teams,
              selected: scopeTeam,
              onChanged: (id) =>
                  ref.read(projectScopeProvider.notifier).set(id),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            children: [
              Expanded(
                child: _SectionHeader(
                  label: scopeTeam?.name ?? l10n.navProjects,
                  selected: location == AppRoutes.projects,
                  onTap: () => go(AppRoutes.projects),
                ),
              ),
              IconButton(
                tooltip: l10n.navNewProject,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.add, size: 20),
                onPressed: newProject,
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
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
                    onTap: () => go(AppRoutes.projects),
                  ),
                ),
                for (final p in shared) projectItem(p),
              ],
              // Címkefelhő: a 10 leggyakoribb címke.
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _SectionHeader(
                    label: l10n.navTags,
                    selected: location == AppRoutes.tags,
                    onTap: () => go(AppRoutes.tags),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 16, 8),
                  child: TagCloud(
                    key: const Key('sidebarTagCloud'),
                    tags: tags.take(_maxTags).toList(),
                    dense: true,
                    onTap: (tag) => go(AppRoutes.search(tag: tag)),
                  ),
                ),
                if (tags.length > _maxTags)
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => go(AppRoutes.tags),
                        icon: const Icon(Icons.more_horiz, size: 18),
                        label: Text(l10n.tagsMore(tags.length - _maxTags)),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ],
          ),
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

const _maxTags = 10;

/// Szekciócím az oldalmenüben (pl. PROJEKTEK, CÍMKÉK); rákattintva a
/// hozzá tartozó oldal nyílik meg.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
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
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    this.icon,
    this.selectedIcon,
    this.leading,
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
  final String label;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A kiválasztott elem teli, brand színű kiemelés.
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    return Padding(
      // A menüpontok között nincs térköz.
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.controlRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.controlRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                leading ??
                    Icon(
                      selected ? (selectedIcon ?? icon) : icon,
                      size: 22,
                      color: fg,
                    ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: fg,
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
                    Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: scheme.copyWith(primary: scheme.onPrimary),
                      ),
                      child: trailing!,
                    )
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
class _TierBadge extends StatelessWidget {
  const _TierBadge({super.key, required this.pro, required this.onTap});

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
          child: Text(
            pro ? l10n.tierBadgePro : l10n.tierBadgeFree,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: pro ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
