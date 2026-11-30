import 'package:material_ui/material_ui.dart';

/// Ha a gyermekén belül a fókuszban lévő mezőn kívülre koppintanak (gomb,
/// chip, kapcsoló, választó...), a fókusz elengedése. Így a felugró
/// választók bezárása után sem ugrik vissza a fókusz (és a billentyűzet) a
/// korábban szerkesztett mezőre.
class TapOutsideUnfocus extends StatelessWidget {
  const TapOutsideUnfocus({super.key, required this.child});

  final Widget child;

  static void _onPointerDown(PointerDownEvent event) {
    final focus = FocusManager.instance.primaryFocus;
    if (focus == null || focus is FocusScopeNode) return;
    final box = focus.context?.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    // A fókuszban lévő mezőre koppintva maradjon a fókusz.
    if (box.paintBounds.contains(box.globalToLocal(event.position))) return;
    focus.unfocus();
  }

  @override
  Widget build(BuildContext context) =>
      Listener(onPointerDown: _onPointerDown, child: child);
}
