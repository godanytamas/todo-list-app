import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

import '../../../core/widgets/count_badge.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_logo.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../search/application/search_providers.dart';
import '../../search/presentation/tag_cloud.dart';
import '../../projects/presentation/widgets/project_appearance.dart';
import '../../projects/presentation/widgets/project_editor_dialog.dart';
import '../../tasks/application/tasks_providers.dart';
import '../../profile/application/user_profile.dart';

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
    final all = (ref.watch(projectsProvider).value ?? const [])
        .where((p) => !p.archived)
        .toList();
    // Saját projektek, alattuk külön a velem megosztottak.
    final projects = all.where((p) => p.isOwner(uid)).toList();
    final shared = all.where((p) => !p.isOwner(uid)).toList();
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
              Expanded(
                child: Text(
                  l10n.appName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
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
        Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            children: [
              Expanded(
                child: _SectionHeader(
                  label: l10n.navProjects,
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
    this.trailing,
    required this.selected,
    required this.onTap,
  });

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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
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
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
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

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
