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

const Map<int, String> _numberNames = {
  1: 'واحد',
  2: 'اثنان',
  3: 'ثلاثة',
  4: 'أربعة',
  5: 'خمسة',
  6: 'ستة',
  7: 'سبعة',
  8: 'ثمانية',
  9: 'تسعة',
  10: 'عشرة',
};

/// المرحلة ١: اكتشف الأرقام — تعرّف على الرقم (صوت + شكل + عدد التفاح)
/// ثم اختبر نفسك واختر الرقم الصحيح.
/// عند الانتهاء: `Navigator.pop(context, {'stars': stars, 'coins': coins})`
class StageOneLevelScreen extends StatefulWidget {
  const StageOneLevelScreen({
    super.key,
    required this.levelNumber,
    required this.levelTitle,
    required this.targetNumbers,
  });

  final int levelNumber;
  final String levelTitle;
  final List<int> targetNumbers;

  @override
  State<StageOneLevelScreen> createState() => _StageOneLevelScreenState();
}

class _StageOneLevelScreenState extends State<StageOneLevelScreen>
    with SingleTickerProviderStateMixin {
  final _rnd = Random();
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  late List<int> _questions;
  late List<int> _choices;
  int _qi = 0;
  int _mistakes = 0;
  int _tapCount = 0;
  bool _discovery = true; // يبدأ باستكشاف الرقم ثم اختباره
  bool _locked = false;
  int? _rightPick;
  final Set<int> _wrong = {};
  String _speech = '';

  int get _target => _questions[_qi];
  String get _word => _numberNames[_target] ?? '';

  @override
  void initState() {
    super.initState();
    _questions = List<int>.from(widget.targetNumbers)..shuffle();
    if (_questions.length > 4) {
      _questions = _questions.sublist(0, 4);
    }
    _prepareStep();
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _play(String file) {
    try {
      AudioService.instance.playSfx(file);
    } catch (_) {}
  }

  void _sayNumber(int n) {
    try {
      AudioService.instance.playNumberAudio(n);
    } catch (_) {}
  }

  void _prepareStep() {
    final set = <int>{_target};
    while (set.length < 3) {
      set.add(_rnd.nextInt(10) + 1);
    }
    _choices = set.toList()..shuffle(_rnd);
    _wrong.clear();
    _rightPick = null;
    _locked = false;
    _discovery = true;
    _speech = 'هذا هو الرقم $_word! المسه لتسمعه 🔊';
     _sayNumber(_target);
  }

  void _startTest() {
    HapticFeedback.lightImpact();
    setState(() {
      _discovery = false;
      _speech = 'استمع جيداً ثم اختر الرقم ($_word)';
    });
      _sayNumber(_target);
  }

  void _onChoice(int v) {
    if (_locked || _wrong.contains(v)) return;
    if (v == _target) {
      HapticFeedback.mediumImpact();
      _play('correct.mp3');
      setState(() {
        _rightPick = v;
        _locked = true;
        _speech = 'أحسنت! هذا هو الرقم $_word ✅';
      });
      Future.delayed(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        if (_qi + 1 < _questions.length) {
          setState(() {
            _qi++;
            _prepareStep();
          });
        } else {
          _finish();
        }
      });
    } else {
      HapticFeedback.heavyImpact();
      _play('wrong.mp3');
      setState(() {
        _mistakes++;
        _wrong.add(v);
        _speech = 'ليس هذا الرقم 🤔 اضغط 🔊 واستمع من جديد';
      });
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
                                Expanded(
                                  child: _discovery
                                      ? _discoveryView(landscape)
                                      : _testView(),
                                ),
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
    final done = _qi + (_rightPick != null ? 1 : 0);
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
              children: List.generate(_questions.length, (i) {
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
    final text = _discovery
        ? 'تعرّف على الرقم ${_ar(_target)} 🌟'
        : 'أين الرقم ($_word)؟ 🔍';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
        child: child,
      ),
      child: Container(
        key: ValueKey('$_qi$_discovery'),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _discovery
                ? const [Color(0xFF66BB6A), Color(0xFF2E7D32)]
                : const [Color(0xFFFFA726), Color(0xFFFF7043)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 2,
                ),
              ),
            ),
            if (!_discovery) ...[
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () =>  _sayNumber(_target),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: const Icon(Icons.volume_up_rounded,
                      color: Color(0xFFFF7043), size: 26),
                ),
              ),
            ],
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
            offset: Offset(0, -8 * Curves.easeInOut.transform(_bob.value)),
            child: child,
          ),
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: const Color(0xFF8D6E63), width: 3),
            ),
            child: const Text('🦊', style: TextStyle(fontSize: 46)),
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
                  fontSize: 35,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF4E342E),
                  height: 2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ───────────── discovery phase ─────────────

  Widget _numberCard() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
         _sayNumber(_target);
        setState(() => _tapCount++);
      },
      child: TweenAnimationBuilder<double>(
        key: ValueKey('card$_qi$_tapCount'),
        tween: Tween(begin: 0.8, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.elasticOut,
        builder: (_, t, child) => Transform.scale(scale: t, child: child),
        child: Container(
          width: 210,
          height: 240,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFFFF8E1)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: const Color(0xFFFFA000), width: 5),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withValues(alpha: 0.5),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _ar(_target),
                  style: const TextStyle(
                    fontSize: 100,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFE53935),
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _word,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4E342E),
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                const Icon(Icons.volume_up_rounded,
                    color: Color(0xFFFFA000), size: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _apples() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: List.generate(_target, (i) {
          return TweenAnimationBuilder<double>(
            key: ValueKey('apple$_qi$i'),
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 400 + i * 120),
            curve: Curves.elasticOut,
            builder: (_, t, child) => Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.scale(scale: t, child: child),
            ),
            child: const Text('🍎', style: TextStyle(fontSize: 52)),
          );
        }),
      ),
    );
  }

  Widget _discoveryView(bool landscape) {
    final content = landscape
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _numberCard(),
              const SizedBox(width: 24),
              _apples(),
            ],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _numberCard(),
              const SizedBox(height: 16),
              _apples(),
            ],
          );
    return Column(
      children: [
        Expanded(
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: content),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: GestureDetector(
          onTap: _startTest,
          child: Container(
            height: 120,
            width: 360,
            padding: const EdgeInsets.symmetric(horizontal: 40),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF81C784), Color(0xFF2E7D32)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_arrow_rounded, color: Colors.white, size: 50),
                SizedBox(width: 10),
                Text(
                  'هيا نلعب!',
                  style: TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ],
    );
  }

  // ───────────── test phase ─────────────

  Widget _testView() {
    const palette = [
      [Color(0xFF64B5F6), Color(0xFF1E88E5)],
      [Color(0xFFBA68C8), Color(0xFF8E24AA)],
      [Color(0xFFFFB74D), Color(0xFFF57C00)],
    ];
    return Center(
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

          Widget card = GestureDetector(
            onTap: () => _onChoice(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 140,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 5))
                ],
              ),
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    isRight ? '✓ ${_ar(v)}' : _ar(v),
                    style: const TextStyle(
                      fontSize: 82,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          );

          if (isWrong) {
            card = TweenAnimationBuilder<double>(
              key: ValueKey('w$v$_mistakes'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 450),
              builder: (_, t, child) => Transform.translate(
                offset: Offset(sin(t * pi * 6) * 10 * (1 - t), 0),
                child: child,
              ),
              child: card,
            );
          }

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: card,
            ),
          );
        }),
      ),
    );
  }
}
