import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Letisztult, vektoros zen grafika (kőhalom, gereblyézett homok, nap,
/// levél) az üres összesítőhöz. A téma színeiből rajzol, így világos és
/// sötét módban is illeszkedik.
class ZenIllustration extends StatelessWidget {
  const ZenIllustration({super.key, this.width = 320});

  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: width * _aspect,
      child: CustomPaint(painter: _ZenPainter(scheme)),
    );
  }
}

const _aspect = 0.72;

class _ZenPainter extends CustomPainter {
  _ZenPainter(this.scheme);

  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    // Logikai koordináták: 320 × 230.
    final s = size.width / 320;
    canvas.scale(s);

    final primary = scheme.primary;
    Color tone(double t) => Color.lerp(primary, scheme.surface, t)!;
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Nap.
    canvas.drawCircle(
      const Offset(218, 74),
      52,
      fill..color = primary.withValues(alpha: 0.10),
    );
    canvas.drawCircle(
      const Offset(218, 74),
      34,
      fill..color = primary.withValues(alpha: 0.10),
    );

    // Gereblyézett homok: koncentrikus ellipszisek a kövek körül.
    stroke
      ..strokeWidth = 2
      ..color = primary.withValues(alpha: 0.16);
    for (var i = 0; i < 4; i++) {
      final w = 150.0 + i * 44;
      final h = 26.0 + i * 12;
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(160, 190), width: w, height: h),
        math.pi * 0.98,
        math.pi * 1.04,
        false,
        stroke,
      );
    }
    // Talaj vonal.
    stroke
      ..strokeWidth = 2.5
      ..color = scheme.onSurfaceVariant.withValues(alpha: 0.22);
    canvas.drawLine(const Offset(28, 204), const Offset(292, 204), stroke);
    stroke.strokeWidth = 2;
    canvas.drawLine(const Offset(70, 214), const Offset(250, 214), stroke);

    // Kőhalom alulról felfelé.
    void stone(Offset c, double w, double h, Color color) {
      final r = Rect.fromCenter(center: c, width: w, height: h);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.elliptical(w / 2, h / 2)),
        fill..color = color,
      );
    }

    stone(const Offset(160, 186), 124, 34, tone(0.0));
    stone(const Offset(156, 156), 94, 30, tone(0.22));
    stone(const Offset(163, 129), 66, 25, tone(0.42));
    stone(const Offset(159, 107), 38, 19, tone(0.6));

    // Fény a köveken (egy-egy világosabb sáv, flat).
    stroke
      ..strokeWidth = 3
      ..color = Colors.white.withValues(alpha: 0.28);
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(160, 186), width: 100, height: 22),
      math.pi * 1.15,
      math.pi * 0.35,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(156, 156), width: 74, height: 18),
      math.pi * 1.15,
      math.pi * 0.35,
      false,
      stroke,
    );

    // Hajtás két levéllel a kövek mellett.
    stroke
      ..strokeWidth = 2.5
      ..color = tone(0.15);
    final stem = Path()
      ..moveTo(82, 204)
      ..quadraticBezierTo(78, 176, 88, 150);
    canvas.drawPath(stem, stroke);
    Path leaf(Offset base, Offset tip, double bulge) {
      final mid = Offset.lerp(base, tip, 0.5)!;
      final dir = tip - base;
      final normal = Offset(-dir.dy, dir.dx) / dir.distance * bulge;
      return Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          mid.dx + normal.dx,
          mid.dy + normal.dy,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          mid.dx - normal.dx,
          mid.dy - normal.dy,
          base.dx,
          base.dy,
        );
    }

    fill.color = tone(0.3);
    canvas.drawPath(
      leaf(const Offset(86, 164), const Offset(58, 140), 10),
      fill,
    );
    fill.color = tone(0.5);
    canvas.drawPath(
      leaf(const Offset(88, 152), const Offset(110, 124), 9),
      fill,
    );

    // Néhány apró kavics.
    fill.color = tone(0.55);
    canvas.drawCircle(const Offset(236, 198), 5, fill);
    canvas.drawCircle(const Offset(250, 200), 3, fill);
    canvas.drawCircle(const Offset(110, 200), 3.5, fill);
  }

  @override
  bool shouldRepaint(_ZenPainter old) => old.scheme != scheme;
}
