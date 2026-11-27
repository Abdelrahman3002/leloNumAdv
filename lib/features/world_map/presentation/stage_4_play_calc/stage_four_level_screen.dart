import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/core/widgets/pond_background.dart';
import 'package:num_adventure/core/widgets/sound_button_overlay.dart';
import 'package:num_adventure/core/widgets/victory_dialog.dart';

const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String _ar(int n) =>
    n.toString().split('').map((c) => _arabicDigits[int.parse(c)]).join();

enum _Kind { pop, balance, eat }

class _Round {
  const _Round(this.kind, this.sub, this.a, this.b, this.ans);
  final _Kind kind;
  final bool sub;
  final int a; // pop/eat: first number · balance: fish already on the right pan
  final int b; // pop/eat: second number
  final int ans;
}

class _Bubble {
  const _Bubble(this.value, this.lane, this.speed, this.phase);
  final int value;
  final int lane;
  final int speed;
  final double phase;
}

/// المرحلة ٤: العب واحسب — ثلاث ألعاب صغيرة في كل مستوى:
///  🫧 فرقعة بالونة الإجابة الصحيحة (وهي تطفو!)
///  ⚖️ وازن الميزان بإضافة الأسماك (الجمع كعدد ناقص)
///  🐻 أطعم الدب ثم احسب كم بقي (الطرح)
/// عند الانتهاء: `Navigator.pop(context, {'stars': stars, 'coins': coins})`
class StageFourLevelScreen extends StatefulWidget {
  const StageFourLevelScreen({super.key, required this.level});

  final int level;

  @override
  State<StageFourLevelScreen> createState() => _StageFourLevelScreenState();
}

class _StageFourLevelScreenState extends State<StageFourLevelScreen>
    with TickerProviderStateMixin {
  static const _totalRounds = 5;
  static const _maxByLevel = [5, 8, 10, 15, 20];

  // Replace with real correct/wrong sfx files when they exist in assets.
  static const _sfxTap = 'start.mp3';
  static const _sfxCorrect = 'correct.mp3';

  final _rnd = Random();
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);
  late final AnimationController _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat();

  late final int _lv = (widget.level - 1).clamp(0, 4);
  late final int _max = _maxByLevel[_lv];
  late final List<_Kind> _kinds = _lv == 0
      ? const [_Kind.pop, _Kind.balance, _Kind.pop, _Kind.balance, _Kind.pop]
      : const [_Kind.pop, _Kind.balance, _Kind.eat, _Kind.pop, _Kind.balance];

  int _round = 0;
  int _mistakes = 0;
  bool _locked = false;
  String _speech = '';
  late _Round _r;

  // pop
  List<_Bubble> _bubbles = [];
  final Set<int> _popped = {};
  int? _rightBubble;

  // balance
  int _x = 0;

  // eat
  final Set<int> _eaten = {};
  List<int> _choices = [];
  final Set<int> _wrong = {};
  int? _rightPick;

  @override
  void initState() {
    super.initState();
    _prepareRound();
  }

  @override
  void dispose() {
    _bob.dispose();
    _flow.dispose();
    super.dispose();
  }

  void _sfx(String f) {
    try {
      AudioService.instance.playSfx(f);
    } catch (_) {}
  }

  // ───────────────────── round setup ─────────────────────

  List<int> _withDistractors(int ans, int count) {
    final set = <int>{ans};
    while (set.length < count) {
      final v = 1 + _rnd.nextInt(_max + 3);
      set.add(v);
    }
    return set.toList()..shuffle(_rnd);
  }

  void _prepareRound() {
    final kind = _kinds[_round];
    _locked = false;
    _popped.clear();
    _rightBubble = null;
    _x = 0;
    _eaten.clear();
    _wrong.clear();
    _rightPick = null;

    switch (kind) {
      case _Kind.pop:
        final sub = _lv >= 1 && _round == 3;
        if (sub) {
          final a = 3 + _rnd.nextInt(_max - 2);
          final b = 1 + _rnd.nextInt(a - 1);
          _r = _Round(kind, true, a, b, a - b);
        } else {
          final c = 2 + _rnd.nextInt(_max - 1);
          final a = 1 + _rnd.nextInt(c - 1);
          _r = _Round(kind, false, a, c - a, c);
        }
        final values = _withDistractors(_r.ans, 4);
        _bubbles = List.generate(
          4,
          (i) => _Bubble(values[i], i, 1 + _rnd.nextInt(2), _rnd.nextDouble()),
        );
        _speech = _r.sub
            ? 'اطرح ثم فرقع البالونة الصحيحة!'
            : 'اجمع ثم فرقع البالونة الصحيحة!';
        break;
      case _Kind.balance:
        final c = 3 + _rnd.nextInt(_max - 2);
        final a = 1 + _rnd.nextInt(c - 1);
        _r = _Round(kind, false, a, c, c - a);
        _speech = 'أضف أسماكاً حتى يتساوى الجانبان!';
        break;
      case _Kind.eat:
        final n = 3 + _rnd.nextInt(min(_max, 10) - 2);
        final k = 1 + _rnd.nextInt(n - 1);
        _r = _Round(kind, true, n, k, n - k);
        _choices = _withDistractors(_r.ans, 3);
        _speech = 'الدب جائع! المس ${_fishWord(k)} لتطعمه.';
        break;
    }
  }

  String _fishWord(int k) {
    if (k == 1) return 'سمكة واحدة';
    if (k == 2) return 'سمكتين';
    if (k <= 10) return '${_ar(k)} أسماك';
    return '${_ar(k)} سمكة';
  }

  // ───────────────────── interactions ─────────────────────

  void _complete(String msg) {
    HapticFeedback.mediumImpact();
    _sfx(_sfxCorrect);
    setState(() {
      _locked = true;
      _speech = msg;
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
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

  void _wrongAnswer(String msg) {
    HapticFeedback.heavyImpact();
      _sfx('wrong.mp3');
    setState(() {
      _mistakes++;
      _speech = msg;
    });
  }

  void _onBubble(int i) {
    if (_locked || _popped.contains(i)) return;
    if (_bubbles[i].value == _r.ans) {
      setState(() => _rightBubble = i);
      _complete('فرقعة ممتازة! الناتج ${_ar(_r.ans)} 🎉');
    } else {
      setState(() => _popped.add(i));
      _wrongAnswer('ليست هذه! حاول مرة أخرى 💪');
    }
  }

  void _changeX(int d) {
    if (_locked) return;
    final nx = (_x + d).clamp(0, _max);
    if (nx == _x) return;
    HapticFeedback.selectionClick();
    _sfx(_sfxTap);
    setState(() => _x = nx);
  }

  void _checkBalance() {
    if (_locked) return;
    if (_x == _r.ans) {
      _complete('اتزن الميزان! ${_ar(_r.a)} + ${_ar(_r.ans)} = ${_ar(_r.b)} ⚖️');
    } else {
      final left = _r.b;
      final right = _r.a + _x;
      _wrongAnswer(left > right
          ? 'الجانب الأيسر أثقل، أضف المزيد 🐠'
          : 'الجانب الأيمن أثقل، أنقص بعض الأسماك');
    }
  }

  void _onFish(int i) {
    if (_locked || _eaten.contains(i)) return;
    if (_eaten.length >= _r.b) {
      setState(() => _speech = 'شبع الدب! الآن احسب كم بقي 🤔');
      return;
    }
    HapticFeedback.selectionClick();
    _sfx(_sfxTap);
    setState(() {
      _eaten.add(i);
      _speech = _eaten.length == _r.b
          ? 'ياممي! أكل ${_fishWord(_r.b)}. كم بقي في الصحن؟'
          : 'ممم... ${_words(_eaten.length)}!';
    });
  }

  String _words(int n) =>
      const ['', 'واحدة', 'اثنتان', 'ثلاث', 'أربع', 'خمس', 'ست', 'سبع', 'ثمان', 'تسع'][min(n, 9)];

  void _onChoice(int v) {
    if (_locked || _eaten.length < _r.b || _wrong.contains(v)) return;
    if (v == _r.ans) {
      setState(() => _rightPick = v);
      _complete('أحسنت! بقي ${_fishWord(v)} ✅');
    } else {
      setState(() => _wrong.add(v));
      _wrongAnswer('عدّ الأسماك المتبقية في الصحن 👀');
    }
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

  // ───────────────────── UI ─────────────────────

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            PondBackground(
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
                                    children: [
                                      Expanded(child: _banner()),
                                      const SizedBox(width: 12),
                                      Expanded(child: _mascotRow()),
                                    ],
                                  )
                                else ...[
                                  _banner(),
                                  const SizedBox(height: 8),
                                  _mascotRow(),
                                ],
                                const SizedBox(height: 10),
                                Expanded(child: _playArea()),
                                ..._bottomControls(),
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
    final done = _round + (_locked ? 1 : 0);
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
                  colors: [Color(0xFFFFB74D), Color(0xFFF57C00)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(Icons.arrow_forward_rounded,
                  color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_totalRounds, (i) {
                  final isDone = i < done;
                  return AnimatedScale(
                    scale: isDone ? 1.25 : 0.9,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.elasticOut,
                    child: Opacity(
                      opacity: isDone ? 1 : (i == _round ? 0.7 : 0.3),
                      child: const Text('🐟', style: TextStyle(fontSize: 24)),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(width: 72), // room for the sound button (top-left)
        ],
      ),
    );
  }

  Widget _banner() {
    final r = _r;
    String eq;
    String hint;
    switch (r.kind) {
      case _Kind.pop:
        eq = '${_ar(r.a)} ${r.sub ? '−' : '+'} ${_ar(r.b)} = ؟';
        hint = r.sub ? 'اطرح ثم فرقع الإجابة 🫧' : 'اجمع ثم فرقع الإجابة 🫧';
        break;
      case _Kind.balance:
        eq = '${_ar(r.a)} + ؟ = ${_ar(r.b)}';
        hint = 'وازن الميزان ⚖️';
        break;
      case _Kind.eat:
        eq = '${_ar(r.a)} − ${_ar(r.b)} = ؟';
        hint = 'أطعم الدب ثم احسب 🐻';
        break;
    }
    String? support;
    if (r.kind == _Kind.pop && _lv <= 1 && r.a <= 10 && r.b <= 10) {
      support = r.sub
          ? '${'🐟' * (r.a - r.b)}${'💨' * r.b}'
          : '${'🐟' * r.a} + ${'🐠' * r.b}';
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
        child: child,
      ),
      child: Container(
        key: ValueKey('$_round'),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF0D3C7A)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 4))
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hint,
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: Colors.white70,
              ),
            ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                eq,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFEB3B),
                  height: 1.15,
                ),
              ),
            ),
            if (support != null)
              Text(support, style: const TextStyle(fontSize: 25)),
          ],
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
            offset: Offset(0, -7 * Curves.easeInOut.transform(_bob.value)),
            child: child,
          ),
          child: Container(
            width: 70,
            height: 70,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: const Color(0xFF8D6E63), width: 3),
            ),
            child: const Text('🐻', style: TextStyle(fontSize: 40)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Container(
              key: ValueKey(_speech),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                  fontSize: 30,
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

  Widget _playArea() {
    final Widget body;
    switch (_r.kind) {
      case _Kind.pop:
        body = _popGame();
        break;
      case _Kind.balance:
        body = _balanceGame();
        break;
      case _Kind.eat:
        body = _eatGame();
        break;
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white54, width: 3),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: body,
      ),
    );
  }

  List<Widget> _bottomControls() {
    switch (_r.kind) {
      case _Kind.pop:
        return const [];
      case _Kind.balance:
        return [const SizedBox(height: 10), _balanceControls()];
      case _Kind.eat:
        return [const SizedBox(height: 10), _choicesRow()];
    }
  }

  // ───────────── game 1: floating bubbles ─────────────

  Widget _popGame() {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        const size = 82.0;
        return AnimatedBuilder(
          animation: _flow,
          builder: (_, __) {
            final t = _flow.value;
            return Stack(
              children: [
                // Decorative swimming fish
                for (var k = 0; k < 2; k++)
                  Positioned(
                    left: ((t * (k + 2) + k * 0.5) % 1.0) * (w + 80) - 40,
                    top: h * (0.25 + 0.4 * k),
                    child: Transform.flip(
                      flipX: true,
                      child: Opacity(
                        opacity: 0.6,
                        child: Text(k == 0 ? '🐠' : '🐡',
                            style: const TextStyle(fontSize: 30)),
                      ),
                    ),
                  ),
                for (var i = 0; i < _bubbles.length; i++)
                  _bubbleWidget(i, t, w, h, size),
              ],
            );
          },
        );
      },
    );
  }

  Widget _bubbleWidget(int i, double t, double w, double h, double size) {
    final b = _bubbles[i];
    final frac = (t * b.speed + b.phase) % 1.0;
    final y = h - frac * (h + size);
    final x = (b.lane + 0.5) * w / _bubbles.length -
        size / 2 +
        sin(t * 2 * pi * b.speed * 2 + b.phase * 6) * 14;
    final popped = _popped.contains(i);
    final right = _rightBubble == i;
    return Positioned(
      left: x,
      top: y,
      width: size,
      height: size,
      child: IgnorePointer(
        ignoring: popped || _locked,
        child: GestureDetector(
          onTap: () => _onBubble(i),
          child: AnimatedScale(
            scale: popped ? 0 : (right ? 1.5 : 1),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: AnimatedOpacity(
              opacity: _locked && !right ? 0.25 : 1,
              duration: const Duration(milliseconds: 300),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.4, -0.5),
                    colors: right
                        ? const [Color(0xFFFFF59D), Color(0xFFFFC107)]
                        : [
                            Colors.white.withValues(alpha: 0.9),
                            const Color(0xFF80DEEA).withValues(alpha: 0.75),
                          ],
                  ),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.4),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Text(
                  right ? '✨${_ar(b.value)}✨' : _ar(b.value),
                  style: TextStyle(
                    fontSize: right ? 20 : 34,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF01579B),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────── game 2: balance scale ─────────────

  Widget _balanceGame() {
    final left = _r.b;
    final right = _r.a + _x;
    final diff = (left - right).clamp(-4, 4);
    final target = diff * 0.055;

    return Center(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 360,
          height: 240,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: target),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (context, th, _) {
              const pivot = Offset(180, 36);
              const len = 105.0;
              const panW = 140.0;
              final lEnd = Offset(
                pivot.dx - len * cos(th),
                pivot.dy + len * sin(th),
              );
              final rEnd = Offset(
                pivot.dx + len * cos(th),
                pivot.dy - len * sin(th),
              );
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ScalePainter(pivot, lEnd, rEnd),
                    ),
                  ),
                  Positioned(
                    left: lEnd.dx - panW / 2,
                    top: lEnd.dy + 34,
                    width: panW,
                    child: _pan(List.generate(left, (_) => '🐟')),
                  ),
                  Positioned(
                    left: rEnd.dx - panW / 2,
                    top: rEnd.dy + 34,
                    width: panW,
                    child: _pan([
                      ...List.generate(_r.a, (_) => '🐟'),
                      ...List.generate(_x, (_) => '🐠'),
                    ]),
                  ),
                  if (left == right)
                    const Positioned(
                      left: 150,
                      top: -4,
                      child: Text('✨', style: TextStyle(fontSize: 26)),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _pan(List<String> fish) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFCC80),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(8),
          bottom: Radius.circular(40),
        ),
        border: Border.all(color: const Color(0xFF8D6E63), width: 3),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final f in fish)
            Text(f, style: const TextStyle(fontSize: 19, height: 1.2)),
        ],
      ),
    );
  }

  Widget _balanceControls() {
    Widget round(IconData icon, VoidCallback onTap, Color color) => GestureDetector(
          onTap: onTap,
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 34),
          ),
        );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          round(Icons.remove_rounded, () => _changeX(-1), const Color(0xFFE57373)),
          Container(
            width: 84,
            height: 58,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF0288D1), width: 3),
            ),
            child: Text(
              '🐠 ${_ar(_x)}',
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: Color(0xFF01579B),
              ),
            ),
          ),
          round(Icons.add_rounded, () => _changeX(1), const Color(0xFF66BB6A)),
          const SizedBox(width: 18),
          GestureDetector(
            onTap: _checkBalance,
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFCA28), Color(0xFFFF8F00)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))
                ],
              ),
              child: const Text(
                'تحقق ✔',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── game 3: feed the bear ─────────────

  Widget _eatGame() {
    final eatenCount = _eaten.length;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Plate
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: const Color(0xFFB0BEC5), width: 5),
              ),
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(_r.a, (i) {
                    final gone = _eaten.contains(i);
                    return GestureDetector(
                      onTap: () => _onFish(i),
                      child: AnimatedScale(
                        scale: gone ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInBack,
                        child: AnimatedOpacity(
                          opacity: gone ? 0 : 1,
                          duration: const Duration(milliseconds: 350),
                          child: const Text('🐟',
                              style: TextStyle(fontSize: 44)),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Bear
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedOpacity(
                opacity: eatenCount > 0 ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text('ياممي!',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFE65100))),
                ),
              ),
              AnimatedScale(
                scale: 1 + 0.06 * eatenCount,
                duration: const Duration(milliseconds: 350),
                curve: Curves.elasticOut,
                child: const Text('🐻', style: TextStyle(fontSize: 86)),
              ),
              Text(
                eatenCount == 0 ? '' : '🐟 × ${_ar(eatenCount)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _choicesRow() {
    const palette = [
      [Color(0xFF64B5F6), Color(0xFF1E88E5)],
      [Color(0xFFBA68C8), Color(0xFF8E24AA)],
      [Color(0xFFFFB74D), Color(0xFFF57C00)],
    ];
    final ready = _eaten.length == _r.b;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: ready ? 1 : 0.4,
      child: IgnorePointer(
        ignoring: !ready,
        child: Row(
          children: List.generate(_choices.length, (idx) {
            final v = _choices[idx];
            final isRight = _rightPick == v;
            final isWrong = _wrong.contains(v);
            final colors = isRight
                ? const [Color(0xFF81C784), Color(0xFF2E7D32)]
                : isWrong
                    ? const [Color(0xFFE57373), Color(0xFFC62828)]
                    : palette[idx % palette.length];
            Widget btn = GestureDetector(
              onTap: () => _onChoice(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 70,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(0, 4))
                  ],
                ),
                child: Text(
                  isRight ? '✓ ${_ar(v)}' : _ar(v),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            );
            if (isWrong) {
              btn = TweenAnimationBuilder<double>(
                key: ValueKey('w$v$_mistakes'),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 450),
                builder: (_, t, child) => Transform.translate(
                  offset: Offset(sin(t * pi * 6) * 10 * (1 - t), 0),
                  child: child,
                ),
                child: btn,
              );
            }
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: btn,
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter(this.pivot, this.l, this.r);

  final Offset pivot;
  final Offset l;
  final Offset r;

  @override
  void paint(Canvas canvas, Size s) {
    const wood = Color(0xFF8D6E63);
    const dark = Color(0xFF5D4037);

    // Stand
    final stand = Path()
      ..moveTo(pivot.dx, pivot.dy)
      ..lineTo(pivot.dx + 36, s.height - 6)
      ..lineTo(pivot.dx - 36, s.height - 6)
      ..close();
    canvas.drawPath(stand, Paint()..color = wood);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(pivot.dx - 70, s.height - 12, 140, 12),
        const Radius.circular(6),
      ),
      Paint()..color = dark,
    );

    // Strings
    final string = Paint()
      ..color = dark
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final e in [l, r]) {
      canvas.drawLine(e, Offset(e.dx - 56, e.dy + 34), string);
      canvas.drawLine(e, Offset(e.dx + 56, e.dy + 34), string);
    }

    // Beam
    canvas.drawLine(
      l,
      r,
      Paint()
        ..color = dark
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(pivot, 12, Paint()..color = const Color(0xFFFFC107));
    canvas.drawCircle(
      pivot,
      12,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _ScalePainter old) =>
      old.pivot != pivot || old.l != l || old.r != r;
}
