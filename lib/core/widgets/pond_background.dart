import 'dart:math';

import 'package:flutter/material.dart';

/// خلفية تحت الماء: أشعة ضوء متمايلة، فقاعات صاعدة، أعشاب بحرية ورمل.
class PondBackground extends StatefulWidget {
  const PondBackground({super.key, required this.child});

  final Widget child;

  @override
  State<PondBackground> createState() => _PondBackgroundState();
}

class _PondBackgroundState extends State<PondBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(painter: _PondPainter(_c.value)),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _PondPainter extends CustomPainter {
  _PondPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final rect = Offset.zero & s;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4DD0E1), Color(0xFF0097A7), Color(0xFF004D5A)],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );

    // Light rays
    final ray = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (var i = 0; i < 5; i++) {
      final x0 = w * (0.05 + 0.22 * i) + sin(t * 2 * pi + i) * 24;
      final path = Path()
        ..moveTo(x0, 0)
        ..lineTo(x0 + 70, 0)
        ..lineTo(x0 + 10 + sin(t * 2 * pi + i) * 30, h)
        ..lineTo(x0 - 120, h)
        ..close();
      canvas.drawPath(path, ray);
    }

    // Rising bubbles
    final r = Random(5);
    final bubble = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var i = 0; i < 22; i++) {
      final x = r.nextDouble() * w;
      final speed = 1 + r.nextInt(3);
      final phase = r.nextDouble();
      final size = 3 + r.nextDouble() * 7;
      final y = h - ((t * speed + phase) % 1.0) * (h + 20) + 10;
      canvas.drawCircle(Offset(x + sin(t * 2 * pi * 2 + i) * 6, y), size, bubble);
    }

    // Sand
    final sand = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.94)
      ..quadraticBezierTo(w * 0.3, h * 0.90, w * 0.55, h * 0.945)
      ..quadraticBezierTo(w * 0.8, h * 0.985, w, h * 0.925)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(sand, Paint()..color = const Color(0xFFE0C88F));

    // Seaweed
    final weed = Paint()
      ..color = const Color(0xFF2E9E57)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < 9; i++) {
      final bx = w * (i + 0.5) / 9;
      final height = 42.0 + (i % 3) * 24;
      final path = Path()..moveTo(bx, h * 0.955);
      for (var k = 1; k <= 4; k++) {
        path.lineTo(
          bx + sin(t * 2 * pi * 3 + i + k) * 9 * k / 2,
          h * 0.955 - height * k / 4,
        );
      }
      canvas.drawPath(path, weed);
    }
  }

  @override
  bool shouldRepaint(covariant _PondPainter old) => old.t != t;
}
