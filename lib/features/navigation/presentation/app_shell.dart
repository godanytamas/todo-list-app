import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/breakpoints.dart';
import '../../team/application/team_providers.dart';
import '../../subscription/application/subscription_providers.dart';
import 'app_sidebar.dart';

/// Az alkalmazás kerete. Széles képernyőn (desktop, tablet) állandó
/// oldalmenü, keskenyen (telefon) ugyanez fiókként (drawer) nyílik.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.location,
    this.tag,
    required this.child,
  });

  final String location;

  /// A cím `tag` paramétere (a projekt címke szűrője).
  final String? tag;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) =>
      _KeepSubscription(child: _layout(context));

  Widget _layout(BuildContext context) {
    final location = widget.location;
    final child = widget.child;
    if (Breakpoints.isWide(context)) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 280,
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: SafeArea(
                  child: AppSidebar(location: location, tag: widget.tag),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }
    return _DrawerScope(
      scaffoldKey: _scaffoldKey,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: Drawer(
          child: SafeArea(
            child: Builder(
              builder: (context) => AppSidebar(
                location: location,
                tag: widget.tag,
                onNavigated: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
        body: child,
      ),
    );
  }
}

/// Bejelentkezve folyamatosan figyeli az előfizetést, hogy a műveletek
/// (pl. jegyzetzár, csatolás) mindig a betöltött csomaggal döntsenek.
class _KeepSubscription extends ConsumerWidget {
  const _KeepSubscription({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(subscriptionProvider, (_, _) {});
    // A csapatom is legyen betöltve (pl. az új projekt csapat kapcsolójához).
    ref.listen(myTeamsProvider, (_, _) {});
    return child;
  }
}

class _DrawerScope extends InheritedWidget {
  const _DrawerScope({required this.scaffoldKey, required super.child});

  final GlobalKey<ScaffoldState> scaffoldKey;

  @override
  bool updateShouldNotify(_DrawerScope oldWidget) => false;
}

/// Menü gomb a fő képernyők AppBar-jába: csak akkor jelenik meg, ha az
/// oldalmenü fiókként (telefonon) működik. Egyébként null.
Widget? shellMenuButton(BuildContext context) {
  final scope = context.getInheritedWidgetOfExactType<_DrawerScope>();
  if (scope == null) return null;
  return IconButton(
    tooltip: context.l10n.navMenu,
    icon: const Icon(Icons.menu),
    onPressed: () => scope.scaffoldKey.currentState?.openDrawer(),
  );
}
