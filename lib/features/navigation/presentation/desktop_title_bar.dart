import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:macos_window_utils/widgets/macos_toolbar_passthrough.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/desktop_window.dart';
import '../../goals/presentation/daily_goal_chip.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/subscription.dart';
import '../../subscription/domain/tier.dart';
import 'app_sidebar.dart';

/// Az asztali app ablakának teteje: a saját fejléc, alatta az app.
///
/// A fejléc egy saját [Overlay]-ben van, a tartalom fölé rajzolva, így a
/// napi cél számláló tooltipje a tartalom fölé nyílhat.
class DesktopTitleBarFrame extends StatelessWidget {
  const DesktopTitleBarFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!DesktopWindow.hasTitleBar) return child;
    return Stack(
      children: [
        Positioned.fill(top: DesktopWindow.titleBarHeight, child: child),
        Positioned(
          left: 0,
          top: 0,
          right: 0,
          height: DesktopWindow.titleBarHeight,
          child: Overlay(
            clipBehavior: Clip.none,
            initialEntries: [
              OverlayEntry(builder: (_) => const DesktopTitleBar()),
            ],
          ),
        ),
      ],
    );
  }
}

/// A saját fejléc (macOS): balra az ablak gombjai után a logó, az app neve
/// és az előfizetés jelvénye, jobbra a napi cél számláló. A háttere az app
/// háttérszíne; az üres részeken az ablak húzható.
class DesktopTitleBar extends ConsumerWidget {
  const DesktopTitleBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final signedIn = ref.watch(currentUidProvider) != null;
    final ownTier = (ref.watch(subscriptionProvider).value ?? Subscription.none)
        .ownEffective;

    return Material(
      key: const Key('desktopTitleBar'),
      color: theme.scaffoldBackgroundColor,
      shape: Border(
        bottom: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: _PassthroughScope(
        child: Padding(
          padding: const EdgeInsets.only(
            left: DesktopWindow.trafficLightsInset,
            right: 16,
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const AppLogo(size: 26),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        context.l10n.appName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (signedIn && ownTier != Tier.team) ...[
                      const SizedBox(width: 8),
                      _Passthrough(
                        child: TierBadge(
                          key: const Key('navTierBadge'),
                          pro: ownTier == Tier.pro,
                          onTap: () => ref
                              .read(appRouterProvider)
                              .go(AppRoutes.settingsSubscription),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (signedIn) const _Passthrough(child: DailyGoalChip()),
            ],
          ),
        ),
      ),
    );
  }
}

/// A natív eszköztár elnyeli a kattintást; a gombokat ez engedi át a
/// Flutternek (csak a valódi macOS ablakban, tesztben nem kell).
class _Passthrough extends StatelessWidget {
  const _Passthrough({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DesktopWindow.isNativeMacOS
      ? MacosToolbarPassthrough(child: child)
      : child;
}

class _PassthroughScope extends StatelessWidget {
  const _PassthroughScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DesktopWindow.isNativeMacOS
      ? MacosToolbarPassthroughScope(child: child)
      : child;
}
