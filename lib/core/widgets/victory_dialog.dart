import 'dart:math';

import 'package:flutter/material.dart';

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String _ar(int n) =>
    n.toString().split('').map((c) => _arabicDigits[int.parse(c)]).join();

/// يعرض شاشة الفوز (نجوم + عملات + كونفيتي) ويكتمل الـ Future عند الإغلاق.
Future<void> showVictoryDialog(
  BuildContext context, {
  required int stars,
  required int coins,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    builder: (_) => VictoryDialog(stars: stars, coins: coins),
  );
}

class VictoryDialog extends StatelessWidget {
  const VictoryDialog({required this.stars, required this.coins});

  final int stars;
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: const _Confetti(),
                ),
              ),
            ),
            Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF8E1), Color(0xFFFFE082)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: const Color(0xFFFFB300), width: 5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🦉', style: TextStyle(fontSize: 56)),
                  const Text(
                    'أحسنت يا بطل!',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF6D4C41),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) {
                      final on = i < stars;
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 600 + i * 300),
                        curve: Curves.elasticOut,
                        builder: (_, t, child) =>
                            Transform.scale(scale: t, child: child),
                        child: Icon(
                          Icons.star_rounded,
                          size: i == 1 ? 78 : 62,
                          color: on
                              ? const Color(0xFFFFC107)
                              : Colors.brown.withValues(alpha: 0.25),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '🪙 +${_ar(coins)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFF57C00),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF43A047),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text(
                        'متابعة',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => CustomPaint(painter: _ConfettiPainter(_c.value)),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;
  static const _colors = [
    Color(0xFFFF5252),
    Color(0xFFFFC107),
    Color(0xFF42A5F5),
    Color(0xFF66BB6A),
    Color(0xFFAB47BC),
  ];

  @override
  void paint(Canvas canvas, Size s) {
    final r = Random(11);
    for (var i = 0; i < 42; i++) {
      final x = r.nextDouble() * s.width;
      final speed = 0.6 + r.nextDouble() * 0.8;
      final phase = r.nextDouble();
      final y = ((t * speed + phase) % 1.0) * (s.height + 40) - 20;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((t * 6 + i) % (2 * pi));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, -3, 10, 6),
          const Radius.circular(2),
        ),
        Paint()..color = _colors[i % _colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
