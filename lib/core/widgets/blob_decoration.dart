import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Lágy, organikus díszítő foltok egy színes felület sarkában (kártyák,
/// fejlécek). A [seed] eltérő formát ad, így a kártyák nem egyformák.
class BlobDecoration extends StatelessWidget {
  const BlobDecoration({
    super.key,
    required this.color,
    this.secondary,
    this.seed = 0,
    this.alignment = Alignment.topRight,
    this.scale = 1,
  });

  final Color color;
  final Color? secondary;
  final int seed;
  final Alignment alignment;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _BlobPainter(
            color: color,
            secondary: secondary,
            seed: seed,
            alignment: alignment,
            scale: scale,
          ),
        ),
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  _BlobPainter({
    required this.color,
    required this.secondary,
    required this.seed,
    required this.alignment,
    required this.scale,
  });

  final Color color;
  final Color? secondary;
  final int seed;
  final Alignment alignment;
  final double scale;

  /// Zárt, kerek folt: a sugár szögenként finoman hullámzik.
  Path _blob(Offset c, double r, int s) {
    final rnd = math.Random(s);
    final n = 7;
    final radii = [
      for (var i = 0; i < n; i++) r * (0.82 + rnd.nextDouble() * 0.3),
    ];
    final pts = [
      for (var i = 0; i < n; i++)
        c +
            Offset(
              math.cos(2 * math.pi * i / n) * radii[i],
              math.sin(2 * math.pi * i / n) * radii[i],
            ),
    ];
    final path = Path();
    for (var i = 0; i < n; i++) {
      final p0 = pts[(i - 1 + n) % n];
      final p1 = pts[i];
      final p2 = pts[(i + 1) % n];
      final p3 = pts[(i + 2) % n];
      if (i == 0) path.moveTo(p1.dx, p1.dy);
      // Catmull-Rom → Bézier, hogy a folt sima legyen.
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final base = math.min(size.width, size.height) * scale;
    final anchor = alignment.alongSize(size);
    final rnd = math.Random(seed);
    final main =
        anchor +
        Offset(
          (rnd.nextDouble() - 0.5) * base * 0.3,
          (rnd.nextDouble() - 0.5) * base * 0.3,
        );
    canvas.drawPath(_blob(main, base * 0.62, seed), Paint()..color = color);
    final second = secondary;
    if (second != null) {
      final dir = Offset(-alignment.x, -alignment.y);
      final c2 = main + dir * base * 0.55 + Offset(0, base * 0.15);
      canvas.drawPath(
        _blob(c2, base * 0.16, seed + 7),
        Paint()..color = second,
      );
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.color != color ||
      old.secondary != secondary ||
      old.seed != seed ||
      old.alignment != alignment ||
      old.scale != scale;
}

/// Szöveg/ikon szín egy színes felületre: sötét háttéren fehér, világoson
/// sötét.
Color onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : const Color(0xFF1B2430);
