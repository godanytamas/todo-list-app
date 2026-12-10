import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A listaoldalak (Összegzés, Keresés, Értesítések, Nemrég befejezett,
/// Időkimutatás) közös tartalomszélessége széles képernyőn (web, desktop).
abstract final class PageWidth {
  /// A tartalom legnagyobb szélessége.
  static const double content = 760;

  /// A legkisebb oldalsó margó (telefonon mindig ennyi).
  static const double minGutter = 16;

  /// Az oldalsó margó, amellyel a tartalom legfeljebb [content] széles és
  /// középen van. Keskeny képernyőn [minGutter], így telefonon nincs változás.
  static double gutter(double available) =>
      math.max(minGutter, (available - content) / 2);
}

/// A rendelkezésre álló szélességből kiszámolja a [PageWidth.gutter]
/// margót, így a görgetősáv az ablak szélén marad, a tartalom középen.
class PageGutterBuilder extends StatelessWidget {
  const PageGutterBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, double gutter) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        builder(context, PageWidth.gutter(constraints.maxWidth)),
  );
}

/// Középre igazítja és legfeljebb [PageWidth.content] szélesre szűkíti a
/// [child]-ot (pl. egy listaelemet), a környezete teljes szélességű marad.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: PageWidth.content),
      child: child,
    ),
  );
}
