import 'dart:math';

import 'package:flutter/material.dart';

/// خلفية مرحة: سماء، شمس متوهجة، غيوم تتحرك، تلال وزهور.
class MeadowBackground extends StatefulWidget {
  const MeadowBackground({super.key, required this.child});

  final Widget child;

  @override
  State<MeadowBackground> createState() => _MeadowBackgroundState();
}

class _MeadowBackgroundState extends State<MeadowBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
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
              animation: _controller,
              builder: (_, __) => CustomPaint(
                painter: _MeadowPainter(_controller.value),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _MeadowPainter extends CustomPainter {
  _MeadowPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final rect = Offset.zero & s;

    // Sky
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6EC6FF), Color(0xFFBDEBFF), Color(0xFFE8F8D8)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    // Sun glow
    final sun = Offset(w * 0.88, h * 0.14);
    canvas.drawCircle(
      sun,
      90,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xAAFFF59D), Color(0x00FFF59D)],
        ).createShader(Rect.fromCircle(center: sun, radius: 90)),
    );
    canvas.drawCircle(sun, 30, Paint()..color = const Color(0xFFFFE066));

    // Clouds
    for (var i = 0; i < 4; i++) {
      final speed = 1.0 + i * 0.5;
      final x = ((t * speed + i * 0.27) % 1.0) * (w + 280) - 140;
      final y = h * (0.07 + 0.08 * i);
      _cloud(canvas, Offset(x, y), 0.8 + 0.2 * (i % 2));
    }

    // Hills
    _hill(canvas, w, h, 0.60, 0.07, const Color(0xFFA5E06F), false);
    _hill(canvas, w, h, 0.72, 0.06, const Color(0xFF7CCB52), true);
    _hill(canvas, w, h, 0.86, 0.05, const Color(0xFF5DB83E), false);

    // Flowers
    final rnd = Random(3);
    const petals = [
      Color(0xFFFF6FA5),
      Color(0xFFFFFFFF),
      Color(0xFFFFB347),
      Color(0xFFB388FF),
    ];
    for (var i = 0; i < 36; i++) {
      final c = Offset(rnd.nextDouble() * w, h * (0.80 + rnd.nextDouble() * 0.18));
      final r = 3.5 + rnd.nextDouble() * 3;
      final color = petals[i % petals.length];
      for (var p = 0; p < 5; p++) {
        final a = p * 2 * pi / 5;
        canvas.drawCircle(
          c + Offset(cos(a), sin(a)) * r,
          r * 0.75,
          Paint()..color = color,
        );
      }
      canvas.drawCircle(c, r * 0.6, Paint()..color = const Color(0xFFFFE066));
    }
  }

  void _cloud(Canvas canvas, Offset o, double k) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.92);
    canvas.drawCircle(o + Offset(0, 0) * k, 22 * k, p);
    canvas.drawCircle(o + Offset(28 * k, -10 * k), 28 * k, p);
    canvas.drawCircle(o + Offset(58 * k, 0), 22 * k, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx - 22 * k, o.dy, 102 * k, 22 * k),
        Radius.circular(12 * k),
      ),
      p,
    );
  }

  void _hill(Canvas canvas, double w, double h, double base, double amp,
      Color color, bool flip) {
    final dir = flip ? -1 : 1;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * base)
      ..quadraticBezierTo(w * 0.25, h * (base - amp * dir), w * 0.5, h * base)
      ..quadraticBezierTo(
          w * 0.75, h * (base + amp * dir), w, h * (base - amp * 0.5 * dir))
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MeadowPainter old) => old.t != t;
}
