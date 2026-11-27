import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_logo.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/presentation/widgets/project_appearance.dart';
import '../../projects/presentation/widgets/project_editor_dialog.dart';
import '../../tasks/application/tasks_providers.dart';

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
    final projects = (ref.watch(projectsProvider).value ?? const [])
        .where((p) => !p.archived)
        .toList();
    final counts = ref.watch(openCountsProvider).byProject;

    void go(String path) {
      onNavigated?.call();
      context.go(path);
    }

    Future<void> newProject() async {
      onNavigated?.call();
      final id = await createProjectFlow(context, ref);
      if (id != null && context.mounted) context.go(AppRoutes.project(id));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Logó és név.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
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
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(left: 12, right: 8),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => go(AppRoutes.projects),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Text(
                      l10n.navProjects.toUpperCase(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w600,
                        color: location == AppRoutes.projects
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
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
          child: projects.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                  child: Text(
                    l10n.navNoProjects,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final p in projects)
                      _NavItem(
                        leading: ProjectAvatar(
                          colorValue: p.colorValue,
                          iconKey: p.iconKey,
                          size: 26,
                        ),
                        label: p.name,
                        trailing: (counts[p.id] ?? 0) > 0
                            ? '${counts[p.id]}'
                            : null,
                        selected: location.startsWith(AppRoutes.project(p.id)),
                        onTap: () => go(AppRoutes.project(p.id)),
                      ),
                  ],
                ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: _NavItem(
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings,
            label: l10n.navSettings,
            selected: location.startsWith(AppRoutes.settings),
            onTap: () => go(AppRoutes.settings),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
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
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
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
                if (trailing != null)
                  Text(
                    trailing!,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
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
