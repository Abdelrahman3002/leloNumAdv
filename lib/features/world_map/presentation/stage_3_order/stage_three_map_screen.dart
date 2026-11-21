import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/core/widgets/meadow_background.dart';
import 'package:num_adventure/core/widgets/sound_button_overlay.dart';
import 'package:num_adventure/features/world_map/presentation/stage_3_order/stage_three_level_screen.dart';

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';
String _ar(int n) =>
    n.toString().split('').map((c) => _arabicDigits[int.parse(c)]).join();

/// المرحلة ٣: هيا نعد — خريطة المستويات (٥ مستويات).
class StageThreeMapScreen extends StatefulWidget {
  const StageThreeMapScreen({super.key, this.initialCoins = 0});

  final int initialCoins;

  @override
  State<StageThreeMapScreen> createState() => _StageThreeMapScreenState();
}

class _StageThreeMapScreenState extends State<StageThreeMapScreen>
    with SingleTickerProviderStateMixin {
  // Physical alignments (x: -1 left … 1 right). Path goes left → right.
  static const _alignments = [
    Alignment(-0.78, 0.45),
    Alignment(-0.40, -0.25),
    Alignment(0.0, 0.40),
    Alignment(0.40, -0.25),
    Alignment(0.78, 0.35),
  ];

  late int _coins = widget.initialCoins;
  final Map<int, int> _levelStars = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  int get _totalStars => _levelStars.values.fold(0, (a, b) => a + b);

  bool _unlocked(int level) => level == 1 || (_levelStars[level - 1] ?? 0) > 0;

  int get _currentLevel {
    for (var l = 1; l <= 5; l++) {
      if (_unlocked(l) && (_levelStars[l] ?? 0) == 0) return l;
    }
    return 0;
  }

  Future<void> _openLevel(int level) async {
    if (!_unlocked(level)) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.lightImpact();
    try {
      AudioService.instance.playSfx('start.mp3');
    } catch (_) {}

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => StageThreeLevelScreen(level: level)),
    );
    if (result == null || !mounted) return;
    final stars = (result['stars'] as int?) ?? 0;
    final coins = (result['coins'] as int?) ?? 0;
    setState(() {
      if (stars > (_levelStars[level] ?? 0)) _levelStars[level] = stars;
      _coins += coins;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            MeadowBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    _header(),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final size = Size(c.maxWidth, c.maxHeight);
                          final pts = _alignments
                              .map((a) => a.alongSize(size))
                              .toList();
                          return Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _PathPainter(pts),
                                ),
                              ),
                              _decor('🌳', const Alignment(0.95, -0.6), 56, size),
                              _decor('🌰', const Alignment(0.15, -0.75), 40, size),
                              _decor('🌳', const Alignment(-0.95, -0.7), 60, size),
                              _decor('🍄', const Alignment(0.6, 0.85), 34, size),
                              _decor('🐿️', const Alignment(-0.15, -0.55), 44, size),
                              for (var i = 0; i < 5; i++)
                                _node(i + 1, pts[i]),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SoundButtonOverlay(leftOffset: 60),
          ],
        ),
      ),
    );
  }

  Widget _decor(String e, Alignment a, double size, Size area) {
    final p = a.alongSize(area);
    return Positioned(
      left: p.dx - size / 2,
      top: p.dy - size / 2,
      child: Text(e, style: TextStyle(fontSize: size)),
    );
  }

  Widget _header() {
    // Physical layout (left → right): back, sound, title, stars, coins.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5AB0FF), Color(0xFF2F7BE0)],
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: const Icon(Icons.arrow_back_rounded,
                    color: Colors.white, size: 28),
              ),
            ),
            const SizedBox(width: 80), // room for the sound button
            Expanded(
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFA726), Color(0xFFFF7043)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: const Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      '٣. رتب واكتشف 🌉',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _chip('⭐', '${_ar(_totalStars)}/${_ar(15)}'),
            const SizedBox(width: 8),
            _chip('🪙', _ar(_coins)),
          ],
        ),
      ),
    );
  }

  Widget _chip(String emoji, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF8D6E63), width: 2),
      ),
      child: Text(
        '$emoji $text',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w900,
          color: Color(0xFF5D4037),
        ),
      ),
    );
  }

  Widget _node(int level, Offset center) {
    const d = 84.0;
    final unlocked = _unlocked(level);
    final stars = _levelStars[level] ?? 0;
    final isCurrent = _currentLevel == level;

    Widget circle = Container(
      width: d,
      height: d,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: unlocked
              ? const [Color(0xFFFFCA28), Color(0xFFFF8F00)]
              : const [Color(0xFFBDBDBD), Color(0xFF757575)],
        ),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: (unlocked ? Colors.orange : Colors.black)
                .withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: unlocked
          ? Text(
              _ar(level),
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.lock_rounded, color: Colors.white, size: 36),
    );

    if (isCurrent) {
      circle = AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) => Transform.scale(
          scale: 1 + 0.1 * _pulse.value,
          child: child,
        ),
        child: circle,
      );
    }

    return Positioned(
      left: center.dx - d / 2,
      top: center.dy - d / 2,
      width: d,
      child: GestureDetector(
        onTap: () => _openLevel(level),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            circle,
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Icon(
                  Icons.star_rounded,
                  size: 22,
                  color: i < stars
                      ? const Color(0xFFFFC107)
                      : Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.pts);

  final List<Offset> pts;

  @override
  void paint(Canvas canvas, Size size) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final ctrl = Offset(mid.dx, i.isEven ? mid.dy + 60 : mid.dy - 60);
      path.quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE8C98B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 38
        ..strokeCap = StrokeCap.round,
    );

    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final PathMetric m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 14), dash);
        d += 30;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.pts != pts;
}
