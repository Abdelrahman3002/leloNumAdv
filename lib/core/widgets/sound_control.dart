import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';

/// Music/SFX speaker button with bounce, pulse rotation, sound-wave rings,
/// and a sound control dialog — identical across home and world map screens.
class SoundControlButton extends StatefulWidget {
  const SoundControlButton({super.key, required this.audio, this.onPressed});

  final AudioService audio;
  final VoidCallback? onPressed;

  @override
  State<SoundControlButton> createState() => _SoundControlButtonState();
}

class _SoundControlButtonState extends State<SoundControlButton>
    with TickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _rotateAnimation = Tween<double>(begin: -0.05, end: 0.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _bounceController.forward().then((_) => _bounceController.reverse());
    widget.audio.ensureUnblocked();
    if (widget.onPressed != null) {
      widget.onPressed!();
    } else {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (_) => SoundControlDialog(audio: widget.audio),
      );
    }
  }

  IconData _getIcon() {
    final audio = widget.audio;
    if (!audio.musicEnabled && !audio.sfxEnabled) {
      return Icons.volume_off_rounded;
    } else if (!audio.musicEnabled) {
      return Icons.music_off_rounded;
    } else if (!audio.sfxEnabled) {
      return Icons.volume_mute_rounded;
    } else if (audio.musicVolume > 0.5 || audio.sfxVolume > 0.5) {
      return Icons.volume_up_rounded;
    } else {
      return Icons.volume_down_rounded;
    }
  }

  bool _isMuted() {
    final audio = widget.audio;
    return !audio.musicEnabled && !audio.sfxEnabled;
  }

  List<Color> _getGradientColors() {
    if (_isMuted()) {
      return [const Color(0xFFBDBDBD), const Color(0xFF9E9E9E)];
    }
    return [
      const Color(0xFF64B5F6),
      const Color(0xFF1976D2),
      const Color(0xFF0D47A1),
    ];
  }

  List<Color> _getGlowColors() {
    if (_isMuted()) {
      return [Colors.grey.withValues(alpha: 0.3), Colors.grey.withValues(alpha: 0.1)];
    }
    return [
      const Color(0xFF64B5F6).withValues(alpha: 0.5),
      const Color(0xFF1976D2).withValues(alpha: 0.3),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isMuted = _isMuted();

    return ScaleTransition(
      scale: _bounceAnimation,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseAnimation, _rotateAnimation]),
        builder: (context, child) {
          final showPulse = !isMuted;
          return Transform.rotate(
            angle: showPulse ? _rotateAnimation.value : 0,
            child: Transform.scale(
              scale: showPulse ? _pulseAnimation.value : 1.0,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(32),
                  onTap: _handleTap,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _getGradientColors(),
                      ),
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [
                        BoxShadow(
                          color: _getGlowColors()[0],
                          blurRadius: showPulse ? 24 : 16,
                          spreadRadius: showPulse ? 4 : 2,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: Colors.white.withValues(alpha: isMuted ? 0.1 : 0.25),
                          blurRadius: 4,
                          spreadRadius: -2,
                          offset: const Offset(0, -2),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (showPulse) ...[
                          SoundWaveRing(
                            delay: 0.0,
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                          SoundWaveRing(
                            delay: 0.3,
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                          SoundWaveRing(
                            delay: 0.6,
                            color: Colors.white.withValues(alpha: 0.05),
                          ),
                        ],
                        Icon(
                          _getIcon(),
                          color: isMuted ? Colors.white.withValues(alpha: 0.7) : Colors.white,
                          size: 34,
                          shadows: [
                            Shadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        Positioned(
                          top: 4,
                          left: 8,
                          right: 8,
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withValues(alpha: isMuted ? 0.15 : 0.3),
                                  Colors.transparent,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class SoundWaveRing extends StatefulWidget {
  const SoundWaveRing({super.key, required this.delay, required this.color});

  final double delay;
  final Color color;

  @override
  State<SoundWaveRing> createState() => _SoundWaveRingState();
}

class _SoundWaveRingState extends State<SoundWaveRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    Future.delayed(Duration(milliseconds: (widget.delay * 1200).round()), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: widget.color, width: 2),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SoundControlDialog extends StatefulWidget {
  const SoundControlDialog({super.key, required this.audio});

  final AudioService audio;

  @override
  State<SoundControlDialog> createState() => _SoundControlDialogState();
}

class _SoundControlDialogState extends State<SoundControlDialog> {
  late double _musicVolume;
  late double _sfxVolume;
  late bool _musicEnabled;
  late bool _sfxEnabled;

  @override
  void initState() {
    super.initState();
    _musicVolume = widget.audio.musicVolume;
    _sfxVolume = widget.audio.sfxVolume;
    _musicEnabled = widget.audio.musicEnabled;
    _sfxEnabled = widget.audio.sfxEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'إعدادات الصوت',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.w900,
            fontSize: 24,
            color: Color(0xFF0D47A1),
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VolumeSection(
              title: 'الموسيقى',
              icon: _musicEnabled ? Icons.music_note_rounded : Icons.music_off_rounded,
              iconColor: _musicEnabled ? const Color(0xFF1976D2) : Colors.grey,
              enabled: _musicEnabled,
              volume: _musicVolume,
              onToggle: (value) {
                setState(() {
                  _musicEnabled = value;
                });
                widget.audio.toggleMusic();
              },
              onVolumeChanged: (value) {
                setState(() {
                  _musicVolume = value;
                });
                widget.audio.setMusicVolume(value);
              },
            ),
            const SizedBox(height: 20),
            VolumeSection(
              title: 'المؤثرات الصوتية',
              icon: _sfxEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              iconColor: _sfxEnabled ? const Color(0xFFFF8F00) : Colors.grey,
              enabled: _sfxEnabled,
              volume: _sfxVolume,
              onToggle: (value) {
                setState(() {
                  _sfxEnabled = value;
                });
                widget.audio.toggleSfx();
              },
              onVolumeChanged: (value) {
                setState(() {
                  _sfxVolume = value;
                });
                widget.audio.setSfxVolume(value);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'إغلاق',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Color(0xFF0D47A1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VolumeSection extends StatelessWidget {
  const VolumeSection({
    super.key,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.enabled,
    required this.volume,
    required this.onToggle,
    required this.onVolumeChanged,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final bool enabled;
  final double volume;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolumeChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: Color(0xFF212121),
                ),
              ),
              const Spacer(),
              Switch(
                value: enabled,
                onChanged: onToggle,
                activeThumbColor: const Color(0xFF1976D2),
                inactiveThumbColor: Colors.grey,
                inactiveTrackColor: Colors.grey[300],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Opacity(
            opacity: enabled ? 1.0 : 0.5,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(Icons.volume_down_rounded, color: Colors.grey, size: 20),
                    Text(
                      '${(volume * 100).round()}%',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                    ),
                    const Icon(Icons.volume_up_rounded, color: Colors.grey, size: 20),
                  ],
                ),
                Slider(
                  value: volume,
                  min: 0.0,
                  max: 1.0,
                  divisions: 20,
                  activeColor: const Color(0xFF1976D2),
                  inactiveColor: const Color(0xFFBBDEFB),
                  thumbColor: const Color(0xFF1976D2),
                  onChanged: enabled ? onVolumeChanged : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
