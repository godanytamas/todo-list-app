import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_font_sizes.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../navigation/presentation/app_shell.dart';
import '../../profile/presentation/profile_view.dart';
import '../../subscription/presentation/subscription_view.dart';
import '../../team/presentation/team_view.dart';
import 'about_view.dart';
import 'appearance_view.dart';
import 'goal_settings_view.dart';
import 'notification_settings_view.dart';
import '../../goals/presentation/daily_goal_chip.dart';

/// A beállítások oldalai, a menüben ebben a sorrendben. A Névjegy mindig az
/// utolsó.
enum SettingsSection {
  profile,
  subscription,
  team,
  goals,
  notifications,
  appearance,
  about;

  static SettingsSection? tryParse(String? name) =>
      values.where((s) => s.name == name).firstOrNull;

  String get route => '${AppRoutes.settings}/$name';

  IconData get icon => switch (this) {
    profile => Icons.person_outline,
    subscription => Icons.workspace_premium_outlined,
    team => Icons.groups_outlined,
    goals => Icons.tune_outlined,
    notifications => Icons.notifications_outlined,
    appearance => Icons.palette_outlined,
    about => Icons.info_outline,
  };

  String title(AppLocalizations l10n) => switch (this) {
    profile => l10n.settingsProfile,
    subscription => l10n.settingsSubscription,
    team => l10n.settingsTeam,
    goals => l10n.settingsGoals,
    notifications => l10n.settingsNotifications,
    appearance => l10n.settingsAppearance,
    about => l10n.settingsAbout,
  };

  Widget view() => switch (this) {
    profile => const ProfileView(),
    subscription => const SubscriptionView(),
    team => const TeamView(),
    goals => const GoalSettingsView(),
    notifications => const NotificationSettingsView(),
    appearance => const AppearanceView(),
    about => const AboutView(),
  };
}

/// Beállítások.
///
/// Széles képernyőn (desktop, web) az oldalmenü mellett egy almenü és
/// jobbra tőle a kiválasztott oldal; ha nincs kiválasztva, az első nyílik
/// meg. Keskeny képernyőn előbb a lista, majd külön oldalon a részletek.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.section});

  final SettingsSection? section;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    if (Breakpoints.isWide(context)) {
      final current = section ?? SettingsSection.values.first;
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 240,
              child: Material(
                color: theme.colorScheme.surfaceContainerLow,
                child: SafeArea(
                  right: false,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    children: [
                      // AppBar magasságú cím: egy szintben az oldalmenü
                      // logójával és a megnyitott oldal címével.
                      Container(
                        height: kToolbarHeight,
                        alignment: AlignmentDirectional.centerStart,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l10n.navSettings,
                          style:
                              theme.appBarTheme.titleTextStyle ??
                              theme.textTheme.titleLarge,
                        ),
                      ),
                      for (final s in SettingsSection.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: ListTile(
                            // Ugyanakkora, mint a főmenü pontjai.
                            leading: Icon(s.icon, size: 22),
                            title: Text(s.title(l10n), style: TextStyle(fontSize: AppFontSizes.navItem)),
                            titleTextStyle: theme.textTheme.bodyMedium,
                            minTileHeight: 44,
                            selected: s == current,
                            // Mint az oldalmenüben: teli brand „pirula”.
                            selectedTileColor: theme.colorScheme.primary,
                            selectedColor: theme.colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppTheme.controlRadius,
                              ),
                            ),
                            onTap: () => context.go(s.route),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Scaffold(
                appBar: AppBar(
                  automaticallyImplyLeading: false,
                  title: Text(current.title(l10n)),
                  actions: appBarActions(),
                ),
                body: current.view(),
              ),
            ),
          ],
        ),
      );
    }

    final s = section;
    if (s != null) {
      return Scaffold(
        appBar: AppBar(
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.settings),
          ),
          title: Text(s.title(l10n)),
          actions: appBarActions(),
        ),
        body: s.view(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: shellMenuButton(context),
        title: Text(l10n.navSettings),
        actions: appBarActions(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Column(
              children: [
                for (final (i, s) in SettingsSection.values.indexed) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(s.icon),
                    title: Text(s.title(l10n)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go(s.route),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
