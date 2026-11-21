import 'package:flutter/material.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/core/widgets/sound_control.dart';

/// زر الموسيقى الموحّد (نفس زر صفحة الخريطة) — يوضع داخل أي [Stack]
/// في أعلى يسار الشاشة. استخدمه في كل الصفحات:
///
/// ```dart
/// Stack(children: [
///   ...محتوى الصفحة...,
///   const SoundButtonOverlay(),
/// ])
/// ```
class SoundButtonOverlay extends StatelessWidget {
  const SoundButtonOverlay({super.key, this.leftOffset = 0});

  /// إزاحة أفقية (لو في زر آخر في أعلى اليسار، مثل زر الرجوع).
  final double leftOffset;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: leftOffset,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SoundControlButton(audio: AudioService.instance),
        ),
      ),
    );
  }
}
