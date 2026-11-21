import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';

class StartButton extends StatefulWidget {
  const StartButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<StartButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.mediumImpact();
    setState(() => _pressed = false);
    AudioService.instance.playSfx('start.mp3');
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'ابدأ اللعب',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => _handleTap(),
        onTapCancel: () {
          if (mounted) setState(() => _pressed = false);
        },
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final scale = _pressed ? 0.92 : 1.0 + (_pulse.value * 0.04);
            return Transform.scale(scale: scale, child: child);
          },
          child: const _ButtonContent(),
        ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent();

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 300, maxWidth: 420),
      height: 96,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFB300), Color(0xFFFF8F00), Color(0xFFF57C00)],
        ),
        borderRadius: BorderRadius.circular(48),
        border: Border.all(color: const Color(0xFFFFF176), width: 5),
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), blurRadius: 20, offset: Offset(0, 10)),
          BoxShadow(color: Color(0x66FF8F00), blurRadius: 30, spreadRadius: 4, offset: Offset(0, 0)),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 6,
            left: 20,
            right: 20,
            child: Container(
              height: 16,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 44),
              const SizedBox(width: 12),
              const Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'ابدأ اللعب',
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontFamilyFallback: ['Tajawal', 'sans-serif'],
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 1.2,
                      shadows: [
                        Shadow(
                            blurRadius: 6,
                            color: Colors.black54,
                            offset: Offset(0, 3)),
                        Shadow(
                            blurRadius: 12,
                            color: Colors.black38,
                            offset: Offset(0, 6)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Positioned(
            top: -8,
            right: -16,
            child: Icon(Icons.star_rounded,
                color: Color(0xFFFFF176), size: 26),
          ),
          const Positioned(
            bottom: -8,
            left: -16,
            child: Icon(Icons.star_rounded,
                color: Color(0xFFFFF176), size: 26),
          ),
        ],
      ),
    );
  }
}