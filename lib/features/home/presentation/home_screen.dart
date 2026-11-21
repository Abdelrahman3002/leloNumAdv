import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/core/widgets/sound_control.dart';
import 'widgets/home_title.dart';
import 'widgets/start_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onStartPressed});

  final VoidCallback? onStartPressed;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioService _audio = AudioService.instance;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF8CE0FF), Color(0xFF7ED957)],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/firstpage.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
              SafeArea(
                child: Listener(
                  onPointerDown: (_) => _audio.ensureUnblocked(),
                  behavior: HitTestBehavior.translucent,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Spacer(flex: 2),
                            const HomeTitle(),
                            const Spacer(flex: 3),
                            StartButton(
                              onPressed: () {
                                // SFX already played in StartButton; ensureUnblocked only needed for BGM on web
                                widget.onStartPressed?.call();
                              },
                            ),
                            const Spacer(flex: 1),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 16,
                        left: 16,
                        child: SoundControlButton(audio: _audio),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
