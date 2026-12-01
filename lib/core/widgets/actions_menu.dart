import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import 'breakpoints.dart';

/// Egy művelet a „…” menüben.
class MenuAction {
  const MenuAction({
    required this.key,
    required this.icon,
    required this.label,
    required this.onSelected,
    this.destructive = false,
  });

  final Key key;
  final IconData icon;
  final String label;
  final VoidCallback onSelected;

  /// Törlés jellegű művelet (piros).
  final bool destructive;
}

/// „…” gomb, ami a műveleteket mutatja: széles képernyőn lenyíló menüben,
/// telefonon alulról felúszó lapon.
class ActionsMenuButton extends StatelessWidget {
  const ActionsMenuButton({
    super.key,
    required this.actions,
    this.icon = Icons.more_vert,
    this.iconColor,
    this.iconSize,
  });

  final List<MenuAction> actions;
  final IconData icon;
  final Color? iconColor;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = scheme.error;
    // Mindenhol egyforma: függőleges „…”, alapból a szöveg színével.
    final color = iconColor ?? scheme.onSurface;
    final tooltip = context.l10n.commonMore;
    if (Breakpoints.isWide(context)) {
      return PopupMenuButton<int>(
        tooltip: tooltip,
        icon: Icon(icon),
        iconColor: color,
        iconSize: iconSize,
        onSelected: (i) => actions[i].onSelected(),
        itemBuilder: (_) => [
          for (final (i, a) in actions.indexed)
            PopupMenuItem(
              key: a.key,
              value: i,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(a.icon, size: 20, color: a.destructive ? error : null),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      a.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: a.destructive ? error : null),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      color: color,
      iconSize: iconSize,
      onPressed: () => unawaited(
        showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final a in actions)
                    ListTile(
                      key: a.key,
                      leading: Icon(
                        a.icon,
                        color: a.destructive ? error : null,
                      ),
                      title: Text(
                        a.label,
                        style: TextStyle(color: a.destructive ? error : null),
                      ),
                      onTap: () {
                        Navigator.pop(sheet);
                        a.onSelected();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
