import 'package:flutter/material.dart';

class HomeTitle extends StatelessWidget {
  const HomeTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final fs = (w * 0.14).clamp(72.0, 96.0);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Positioned(top: -20, left: -30, child: _Star(size: 36, color: Colors.white)),
        Positioned(top: 8, right: -36, child: _Star(size: 28, color: const Color(0xFFFFD426))),
        Positioned(bottom: -16, left: -18, child: _Star(size: 22, color: Colors.white)),
        // Thick outer stroke
        Text(
          'مغامرة الأرقام',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontFamilyFallback: const ['Tajawal', 'sans-serif'],
            fontSize: fs,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 18
              ..color = const Color(0xFF0D47A1),
          ),
        ),
        // Middle white stroke
        Text(
          'مغامرة الأرقام',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontFamilyFallback: const ['Tajawal', 'sans-serif'],
            fontSize: fs,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..color = Colors.white,
          ),
        ),
        // Gradient fill with strong shadow
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF176), Color(0xFFFFB300), Color(0xFFFF8F00)],
          ).createShader(bounds),
          child: Text(
            'مغامرة الأرقام',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontFamilyFallback: const ['Tajawal', 'sans-serif'],
              fontSize: fs,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              shadows: const [
                Shadow(blurRadius: 12, color: Colors.black54, offset: Offset(0, 6)),
                Shadow(blurRadius: 24, color: Colors.black38, offset: Offset(0, 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.star_rounded, size: size, color: color);
  }
}