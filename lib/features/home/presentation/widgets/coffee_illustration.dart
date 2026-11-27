import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Letisztult, vektoros gőzölgő kávéscsésze az üres összesítőhöz. A téma
/// színeiből rajzol, így világos és sötét módban is illeszkedik.
class CoffeeIllustration extends StatelessWidget {
  const CoffeeIllustration({super.key, this.width = 320});

  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      height: width * 0.75,
      child: CustomPaint(painter: _CoffeePainter(scheme)),
    );
  }
}

class _CoffeePainter extends CustomPainter {
  _CoffeePainter(this.scheme);

  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    // Logikai koordináták: 320 × 240.
    canvas.scale(size.width / 320);

    final primary = scheme.primary;
    Color tone(double t) => Color.lerp(primary, scheme.surface, t)!;
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Lágy háttérkör.
    canvas.drawCircle(
      const Offset(160, 138),
      104,
      fill..color = primary.withValues(alpha: 0.06),
    );

    // Gőz: három hullámzó vonal.
    stroke
      ..strokeWidth = 7
      ..color = primary.withValues(alpha: 0.28);
    for (final (x, top) in [(128.0, 58.0), (156.0, 40.0), (184.0, 58.0)]) {
      final p = Path()..moveTo(x, 104);
      final h = 104 - top;
      p
        ..cubicTo(
          x - 14,
          104 - h * 0.25,
          x + 14,
          104 - h * 0.5,
          x,
          104 - h * 0.62,
        )
        ..cubicTo(x - 12, 104 - h * 0.78, x + 8, 104 - h * 0.9, x, top);
      canvas.drawPath(p, stroke);
    }

    // Csészealj.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(158, 202), width: 210, height: 30),
      fill..color = tone(0.72),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(158, 198), width: 150, height: 18),
      fill..color = tone(0.6),
    );

    // Fül (a csésze mögött kezdődik).
    stroke
      ..strokeWidth = 12
      ..color = tone(0.12);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(222, 140), radius: 24),
      -math.pi * 0.42,
      math.pi * 0.95,
      false,
      stroke,
    );

    // Csésze teste.
    final body = Path()
      ..moveTo(92, 116)
      ..cubicTo(92, 166, 116, 196, 158, 196)
      ..cubicTo(200, 196, 224, 166, 224, 116)
      ..close();
    canvas.drawPath(body, fill..color = primary);

    // Fény a csésze bal oldalán (flat sáv).
    stroke
      ..strokeWidth = 6
      ..color = Colors.white.withValues(alpha: 0.22);
    final shine = Path()
      ..moveTo(108, 132)
      ..cubicTo(110, 156, 120, 172, 134, 180);
    canvas.drawPath(shine, stroke);

    // Perem és a kávé.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(158, 116), width: 132, height: 22),
      fill..color = tone(0.18),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(158, 117), width: 114, height: 15),
      fill..color = Color.lerp(tone(0.0), const Color(0xFF6F4E37), 0.55)!,
    );
  }

  @override
  bool shouldRepaint(_CoffeePainter old) => old.scheme != scheme;
}
