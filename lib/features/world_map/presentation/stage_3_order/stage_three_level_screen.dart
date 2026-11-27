import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/core/widgets/meadow_background.dart';
import 'package:num_adventure/core/widgets/sound_button_overlay.dart';
import 'package:num_adventure/core/widgets/victory_dialog.dart';

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String _ar(int n) =>
    n.toString().split('').map((c) => _arabicDigits[int.parse(c)]).join();

/// المرحلة ٣: رتب واكتشف — ساعد السنجاب على عبور النهر برصّ أحجار الجسر
/// بالترتيب الصحيح (تصاعدي أو تنازلي). اسحب الحجر أو المسه ثم المس مكانه.
/// عند الانتهاء: `Navigator.pop(context, {'stars': stars, 'coins': coins})`
class StageThreeLevelScreen extends StatefulWidget {
  const StageThreeLevelScreen({super.key, required this.level});

  final int level;

  @override
  State<StageThreeLevelScreen> createState() => _StageThreeLevelScreenState();
}

class _StageThreeLevelScreenState extends State<StageThreeLevelScreen>
    with SingleTickerProviderStateMixin {
  static const _totalRounds = 5;
  static const _slotsByLevel = [4, 5, 5, 6, 7];
  static const _blanksByLevel = [2, 2, 3, 3, 4];
  static const _limitByLevel = [10, 10, 15, 20, 20];

  // Replace with real correct/wrong sfx files when they exist in assets.
  static const _sfxTap = 'start.mp3';
  static const _sfxCorrect = 'correct.mp3';

  final _rnd = Random();
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  late final int _lv = (widget.level - 1).clamp(0, 4);

  int _round = 0;
  int _mistakes = 0;
  bool _walking = false;
  bool _locked = false;
  bool _desc = false;
  int? _selected;
  int _shakeSlot = -1;
  late List<int> _seq;
  late List<int?> _slots;
  late Set<int> _blankIdx;
  late List<int> _tray;
  String _speech = '';

  @override
  void initState() {
    super.initState();
    _prepareRound();
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _sfx(String file) {
    try {
      AudioService.instance.playSfx(file);
    } catch (_) {}
  }

  void _prepareRound() {
    final n = _slotsByLevel[_lv];
    final blanks = _blanksByLevel[_lv];
    final limit = _limitByLevel[_lv];
    _desc = _lv == 3 ? true : (_lv == 4 ? _rnd.nextBool() : false);
    final start = 1 + _rnd.nextInt(limit - n + 1);
    _seq = List<int>.generate(n, (i) => start + i);
    if (_desc) _seq = _seq.reversed.toList();

    final idx = (List<int>.generate(n, (i) => i)..shuffle(_rnd))
        .take(blanks)
        .toSet();
    _blankIdx = idx;
    _slots = List<int?>.generate(n, (i) => idx.contains(i) ? null : _seq[i]);
    _tray = idx.map((i) => _seq[i]).toList()..shuffle(_rnd);

    _walking = false;
    _locked = false;
    _selected = null;
    _shakeSlot = -1;
    _speech = _desc
        ? 'رتّب من الأكبر إلى الأصغر، وساعدني أعبر النهر!'
        : 'رتّب من الأصغر إلى الأكبر، وساعدني أعبر النهر!';
  }

  void _select(int v) {
    if (_locked) return;
    HapticFeedback.selectionClick();
    _sfx(_sfxTap);
    setState(() => _selected = _selected == v ? null : v);
  }

  void _place(int slot, int value) {
    if (_locked || _slots[slot] != null) return;
    if (_seq[slot] == value) {
      HapticFeedback.mediumImpact();
      _sfx(_sfxCorrect);
      setState(() {
        _slots[slot] = value;
        _tray.remove(value);
        _selected = null;
        _shakeSlot = -1;
        _speech = 'ممتاز! ${_ar(value)} في مكانه ✅';
      });
      if (_tray.isEmpty) _completeRound();
    } else {
      HapticFeedback.heavyImpact();
      _sfx('wrong.mp3');
      setState(() {
        _mistakes++;
        _shakeSlot = slot;
        _selected = null;
        _speech = 'ليس هنا 🤔 انظر إلى الأرقام المجاورة!';
      });
    }
  }

  void _completeRound() {
    setState(() {
      _locked = true;
      _walking = true;
      _speech = 'برافو! عبرت النهر بسلام 🎉';
    });
    Future.delayed(const Duration(milliseconds: 2100), () {
      if (!mounted) return;
      if (_round == _totalRounds - 1) {
        _finish();
      } else {
        setState(() {
          _round++;
          _prepareRound();
        });
      }
    });
  }

  void _finish() {
    final stars = _mistakes == 0 ? 3 : (_mistakes <= 2 ? 2 : 1);
    final coins = stars * 10;
    showVictoryDialog(context, stars: stars, coins: coins).then((_) {
      if (mounted) {
        Navigator.pop(context, {'stars': stars, 'coins': coins});
      }
    });
  }

  // ───────────────────────── UI ─────────────────────────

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
                child: LayoutBuilder(
                  builder: (context, c) {
                    final landscape = c.maxWidth > c.maxHeight * 1.15;
                    return Column(
                      children: [
                        _topBar(),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (landscape)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(child: _banner()),
                                      const SizedBox(width: 12),
                                      Expanded(child: _mascotRow()),
                                    ],
                                  )
                                else ...[
                                  _banner(),
                                  const SizedBox(height: 10),
                                  _mascotRow(),
                                ],
                                const SizedBox(height: 10),
                                Expanded(child: _river()),
                                const SizedBox(height: 10),
                                _trayArea(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SoundButtonOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    final done = _round + (_walking ? 1 : 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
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
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(0, 3))
                ],
              ),
              child: const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: List.generate(_totalRounds, (i) {
                final filled = i < done;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: filled ? const Color(0xFFFFC107) : Colors.white70,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: filled
                          ? [
                              BoxShadow(
                                color: Colors.amber.withValues(alpha: 0.6),
                                blurRadius: 8,
                              )
                            ]
                          : null,
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 72), // room for the sound button (top-left)
        ],
      ),
    );
  }

  Widget _banner() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
        child: child,
      ),
      child: Container(
        key: ValueKey('$_round$_desc'),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF66BB6A), Color(0xFF2E7D32)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))
          ],
        ),
        child: Text(
          _desc ? 'رتّب الأرقام تنازلياً ⬇️' : 'رتّب الأرقام تصاعدياً ⬆️',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 35,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _mascotRow() {
    return Row(
      children: [
        AnimatedBuilder(
          animation: _bob,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, -8 * Curves.easeInOut.transform(_bob.value)),
            child: child,
          ),
          child: Container(
            width: 75,
            height: 75,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: const Color(0xFF8D6E63), width: 3),
            ),
            child: const Text('🐿️', style: TextStyle(fontSize: 40)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Container(
              key: ValueKey(_speech),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 6)
                ],
              ),
              child: Text(
                _speech,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4E342E),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _river() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF81D4FA), Color(0xFF0288D1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _bob,
                builder: (_, __) =>
                    CustomPaint(painter: _WavesPainter(_bob.value)),
              ),
            ),
            // Bridge is always laid out left → right.
            Directionality(
              textDirection: TextDirection.ltr,
              child: LayoutBuilder(
                builder: (context, c) {
                  final n = _slots.length;
                  final size = min(74.0, (c.maxWidth - 120) / n - 8)
                      .clamp(36.0, 74.0);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Banks + walking squirrel
                      SizedBox(
                        height: 85,
                        child: Stack(
                          children: [
                            const Align(
                              alignment: Alignment(-1, 0),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text('🌲', style: TextStyle(fontSize: 60)),
                              ),
                            ),
                            const Align(
                              alignment: Alignment(1, 0),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8),
                                child: Text('🌰', style: TextStyle(fontSize: 60)),
                              ),
                            ),
                            AnimatedAlign(
                              key: ValueKey('sq$_round'),
                              duration: Duration(
                                  milliseconds: _walking ? 1700 : 1),
                              curve: Curves.easeInOut,
                              alignment: _walking
                                  ? const Alignment(0.82, 0)
                                  : const Alignment(-0.82, 0),
                              child: const Text('🐿️',
                                  style: TextStyle(fontSize: 60)),
                            ),
                          ],
                        ),
                      ),
                      // Stones
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          n,
                          (i) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _slot(i, size),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slot(int i, double size) {
    final value = _slots[i];
    Widget child;
    if (value != null) {
      final preset = !_blankIdx.contains(i);
      child = _stone(value, size, preset ? _StoneKind.preset : _StoneKind.placed);
    } else {
      child = DragTarget<int>(
        onWillAcceptWithDetails: (_) => true,
        onAcceptWithDetails: (d) => _place(i, d.data),
        builder: (context, candidates, _) {
          final hot = candidates.isNotEmpty || _selected != null;
          return GestureDetector(
            onTap: () {
              final s = _selected;
              if (s != null) _place(i, s);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: hot ? 0.55 : 0.25),
                borderRadius: BorderRadius.circular(size * 0.28),
                border: Border.all(
                  color: hot ? const Color(0xFFFFEB3B) : Colors.white70,
                  width: 3,
                ),
              ),
              child: Text(
                '؟',
                style: TextStyle(
                  fontSize: size * 0.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          );
        },
      );
      if (_shakeSlot == i) {
        child = TweenAnimationBuilder<double>(
          key: ValueKey('shake$i$_mistakes'),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 450),
          builder: (_, t, c) => Transform.translate(
            offset: Offset(sin(t * pi * 6) * 10 * (1 - t), 0),
            child: c,
          ),
          child: child,
        );
      }
    }
    return child;
  }

  Widget _stone(int v, double size, _StoneKind kind, {bool selected = false}) {
    final colors = switch (kind) {
      _StoneKind.preset => const [Color(0xFFCFD8DC), Color(0xFF78909C)],
      _StoneKind.placed => const [Color(0xFFFFE082), Color(0xFFFFA000)],
      _StoneKind.tray => const [Color(0xFFB39DDB), Color(0xFF673AB7)],
    };
    return AnimatedScale(
      scale: selected ? 1.15 : 1,
      duration: const Duration(milliseconds: 200),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(
            color: selected ? const Color(0xFFFFEB3B) : Colors.white,
            width: selected ? 4 : 3,
          ),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))
          ],
        ),
        child: Text(
          _ar(v),
          style: TextStyle(
            fontSize: size * 0.55,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }

  Widget _trayArea() {
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: _tray.isEmpty
          ? const Center(
              child: Text('🎉', style: TextStyle(fontSize: 36)),
            )
          : Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: _tray.map((v) {
                const size = 66.0;
                final selected = _selected == v;
                return Draggable<int>(
                  data: v,
                  onDragStarted: () => _sfx(_sfxTap),
                  feedback: Material(
                    color: Colors.transparent,
                    child: Transform.scale(
                      scale: 1.2,
                      child: _stone(v, size, _StoneKind.tray),
                    ),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.3,
                    child: _stone(v, size, _StoneKind.tray),
                  ),
                  child: GestureDetector(
                    onTap: () => _select(v),
                    child: _stone(v, size, _StoneKind.tray, selected: selected),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

enum _StoneKind { preset, placed, tray }

class _WavesPainter extends CustomPainter {
  _WavesPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row < 5; row++) {
      final y = s.height * (0.15 + row * 0.2);
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= s.width; x += 8) {
        path.lineTo(x, y + sin((x / 38) + t * pi * 2 + row) * 4);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavesPainter old) => old.t != t;
}
