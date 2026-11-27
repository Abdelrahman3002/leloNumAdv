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

const _words = [
  'صفر', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية',
  'تسعة', 'عشرة', 'أحد عشر', 'اثنا عشر', 'ثلاثة عشر', 'أربعة عشر', 'خمسة عشر',
  'ستة عشر', 'سبعة عشر', 'ثمانية عشر', 'تسعة عشر', 'عشرون',
];

class _Item {
  const _Item(this.emoji, this.plural);
  final String emoji;
  final String plural;
}

const _allItems = [
  _Item('🍎', 'التفاحات'),
  _Item('🍌', 'الموزات'),
  _Item('🍓', 'حبات الفراولة'),
  _Item('⭐', 'النجوم'),
  _Item('🐟', 'الأسماك'),
  _Item('🦋', 'الفراشات'),
  _Item('🍊', 'البرتقالات'),
  _Item('🎈', 'البالونات'),
];

/// المرحلة ٢: هيا نعد — العدّ باللمس ثم اختيار العدد الصحيح.
/// عند الانتهاء: `Navigator.pop(context, {'stars': stars, 'coins': coins})`
class StageTwoLevelScreen extends StatefulWidget {
  const StageTwoLevelScreen({super.key, required this.level});

  final int level;

  @override
  State<StageTwoLevelScreen> createState() => _StageTwoLevelScreenState();
}

class _StageTwoLevelScreenState extends State<StageTwoLevelScreen>
    with SingleTickerProviderStateMixin {
  static const _totalRounds = 5;
  static const _maxByLevel = [5, 7, 10, 12, 15];

  // Put your real correct/wrong sfx file names here when they exist in assets.
  static const _sfxTap = 'start.mp3';
  static const _sfxCorrect = 'correct.mp3';

  final _rnd = Random();
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  late final int _max = _maxByLevel[(widget.level - 1).clamp(0, 4)];
  late final List<int> _targets;
  late final List<_Item> _roundItems;

  int _round = 0;
  int _mistakes = 0;
  bool _locked = false;
  int? _rightPick;
  final Set<int> _wrong = {};
  final Map<int, int> _counted = {}; // item index -> number given
  late List<int> _choices;
  String _speech = '';

  int get _target => _targets[_round];
  _Item get _item => _roundItems[_round];
  bool get _allCounted => _counted.length == _target;

  @override
  void initState() {
    super.initState();
    _targets = [];
    var last = -1;
    for (var i = 0; i < _totalRounds; i++) {
      int v;
      do {
        v = 2 + _rnd.nextInt(_max - 1);
      } while (v == last);
      _targets.add(v);
      last = v;
    }
    _roundItems = (List<_Item>.from(_allItems)..shuffle(_rnd))
        .take(_totalRounds)
        .toList();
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
    _counted.clear();
    _wrong.clear();
    _rightPick = null;
    _locked = false;
    final set = <int>{_target};
    while (set.length < 3) {
      final d = _rnd.nextInt(3) + 1;
      final v = _rnd.nextBool() ? _target + d : _target - d;
      if (v >= 1 && v <= _max + 3) set.add(v);
    }
    _choices = set.toList()..shuffle(_rnd);
    _speech = 'المس كل ${_item.emoji} لنعدّها معاً!';
  }

  void _onItemTap(int i) {
    if (_locked || _counted.containsKey(i)) return;
    HapticFeedback.selectionClick();
    _sfx(_sfxTap);
    final n = _counted.length + 1;
    setState(() {
      _counted[i] = n;
      _speech = n == _target
          ? 'رائع! عددناها كلها 🎉 الآن اختر العدد الصحيح'
          : '${_words[n]}!';
    });
  }

  void _onChoice(int v) {
    if (_locked || !_allCounted || _wrong.contains(v)) return;
    if (v == _target) {
      HapticFeedback.mediumImpact();
      _sfx(_sfxCorrect);
      setState(() {
        _rightPick = v;
        _locked = true;
        _speech = 'أحسنت! العدد ${_words[v]} ✅';
      });
      Future.delayed(const Duration(milliseconds: 1100), () {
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
    } else {
      HapticFeedback.heavyImpact();
      _sfx('wrong.mp3');
      setState(() {
        _mistakes++;
        _wrong.add(v);
        _speech = 'حاول مرة أخرى، عدّ بتمهّل 💪';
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
                            child: landscape
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                          flex: 2, child: _infoPanel(true)),
                                      const SizedBox(width: 12),
                                      Expanded(flex: 3, child: _playArea()),
                                    ],
                                  )
                                : Column(
                                    children: [
                                      _infoPanel(false),
                                      const SizedBox(height: 10),
                                      Expanded(child: _playArea()),
                                      const SizedBox(height: 10),
                                      _choicesRow(),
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
    final done = _round + (_rightPick != null ? 1 : 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        children: [
          _roundButton(Icons.arrow_forward_rounded, () => Navigator.pop(context)),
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

  Widget _roundButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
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
            BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _infoPanel(bool landscape) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Question banner
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
            child: child,
          ),
          child: Container(
            key: ValueKey(_round),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFA726), Color(0xFFFF7043)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))
              ],
            ),
            child: Text(
              'كم عدد ${_item.plural}؟ ${_item.emoji}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Owl mascot + speech bubble
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                child: const Text('🦉', style: TextStyle(fontSize: 50)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Container(
                  key: ValueKey(_speech),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4E342E),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (landscape) ...[
          const Spacer(),
          _choicesRow(),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _playArea() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: LayoutBuilder(
          builder: (context, c) {
            const pad = 10.0;
            final w = c.maxWidth - pad * 2;
            final h = c.maxHeight - pad * 2;
            final n = _target;
            final cols = max(2, sqrt(n * w / max(h, 1)).ceil());
            final rows = (n / cols).ceil();
            final cellW = w / cols;
            final cellH = h / rows;
            final size = (min(cellW, cellH) * 0.78).clamp(36.0, 84.0);

            final r = Random(_round * 97 + widget.level * 13 + n);
            final cells = List<int>.generate(rows * cols, (i) => i)..shuffle(r);

            return Stack(
              children: List.generate(n, (i) {
                final cell = cells[i];
                final cx = (cell % cols + 0.5) * cellW;
                final cy = (cell ~/ cols + 0.5) * cellH;
                final jx = (cellW - size) / 2 * (r.nextDouble() * 2 - 1) * 0.8;
                final jy = (cellH - size) / 2 * (r.nextDouble() * 2 - 1) * 0.8;
                return Positioned(
                  key: ValueKey('$_round-$i'),
                  left: pad + cx - size / 2 + jx,
                  top: pad + cy - size / 2 + jy,
                  width: size,
                  height: size,
                  child: _itemWidget(i, size),
                );
              }),
            );
          },
        ),
      ),
    );
  }

  Widget _itemWidget(int i, double size) {
    final number = _counted[i];
    final counted = number != null;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + i * 70),
      curve: Curves.elasticOut,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: t, child: child),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onItemTap(i),
        child: AnimatedScale(
          scale: counted ? 1.12 : 1.0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.elasticOut,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: counted
                      ? const Color(0xFFFFE082).withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.25),
                  border: Border.all(
                    color: counted ? const Color(0xFFFFB300) : Colors.white70,
                    width: 3,
                  ),
                  boxShadow: counted
                      ? [
                          BoxShadow(
                            color: Colors.amber.withValues(alpha: 0.7),
                            blurRadius: 14,
                          )
                        ]
                      : null,
                ),
              ),
              Text(_item.emoji, style: TextStyle(fontSize: size * 0.58)),
              if (counted)
                Positioned(
                  top: -4,
                  right: -4,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('badge$_round-$i'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.elasticOut,
                    builder: (_, t, child) =>
                        Transform.scale(scale: t, child: child),
                    child: Container(
                      width: max(26, size * 0.4),
                      height: max(26, size * 0.4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF43A047),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        _ar(number),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 23,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choicesRow() {
    const palette = [
      [Color(0xFF64B5F6), Color(0xFF1E88E5)],
      [Color(0xFFBA68C8), Color(0xFF8E24AA)],
      [Color(0xFFFFB74D), Color(0xFFF57C00)],
    ];
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: _allCounted ? 1 : 0.4,
      child: IgnorePointer(
        ignoring: !_allCounted,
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
                height: 86,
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
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isRight ? '✓ ${_ar(v)}' : _ar(v),
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    FittedBox(
                      child: Text(
                        _words[v],
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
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
