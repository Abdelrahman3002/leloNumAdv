import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/core/widgets/sound_button_overlay.dart';
import 'package:num_adventure/features/world_map/presentation/stage_1_discover_numbers/stage_one_map_screen.dart';
import 'package:num_adventure/features/world_map/presentation/stage_2_count/stage_two_map_screen.dart';
import 'package:num_adventure/features/world_map/presentation/stage_3_order/stage_three_map_screen.dart';
import 'package:num_adventure/features/world_map/presentation/stage_4_play_calc/stage_four_map_screen.dart';

class WorldMapScreen extends StatelessWidget {
  const WorldMapScreen({
    super.key,
    this.onStageSelected,
    this.onBackPressed,
    this.coins = 150,
  });

  final ValueChanged<int>? onStageSelected;
  final VoidCallback? onBackPressed;
  final int coins;

  void _handleStageTap(BuildContext context, int stageNumber) {
    HapticFeedback.lightImpact();
    AudioService.instance.playSfx('start.mp3');

    if (stageNumber == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StageOneMapScreen(initialCoins: coins),
        ),
      );
      return;
    }

    if (stageNumber == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StageTwoMapScreen(initialCoins: coins),
        ),
      );
      return;
    }

    if (stageNumber == 3) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StageThreeMapScreen(initialCoins: coins),
        ),
      );
      return;
    }

    if (stageNumber == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => StageFourMapScreen(initialCoins: coins),
        ),
      );
      return;
    }

    onStageSelected?.call(stageNumber);
  }

  Widget _buildStageHitArea({
    required BuildContext context,
    required Size size,
    required double leftFactor,
    required double topFactor,
    required double widthFactor,
    required double heightFactor,
    required int stageNumber,
    required String semanticLabel,
  }) {
    return Positioned(
      left: size.width * leftFactor,
      top: size.height * topFactor,
      width: size.width * widthFactor,
      height: size.height * heightFactor,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            splashColor: Colors.amber.withValues(alpha: 0.25),
            highlightColor: Colors.white.withValues(alpha: 0.12),
            onTap: () => _handleStageTap(context, stageNumber),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Listener(
          onPointerDown: (_) => AudioService.instance.ensureUnblocked(),
          behavior: HitTestBehavior.translucent,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Complete illustrated Adventure Map scene
              Positioned.fill(
                child: Image.asset(
                  'assets/images/page2.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stackTrace) => Image.asset(
                    'assets/images/page2.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),

              // Stage 1: ١. أكتشف الأرقام (lower-left sign & 123 fox area)
              _buildStageHitArea(
                context: context,
                size: size,
                leftFactor: 0.03,
                topFactor: 0.58,
                widthFactor: 0.28,
                heightFactor: 0.36,
                stageNumber: 1,
                semanticLabel: 'المرحلة ١: أكتشف الأرقام',
              ),

              // Stage 2: ٢. هيا تعد (upper-left/center apple tree & owl area)
              _buildStageHitArea(
                context: context,
                size: size,
                leftFactor: 0.25,
                topFactor: 0.28,
                widthFactor: 0.26,
                heightFactor: 0.38,
                stageNumber: 2,
                semanticLabel: 'المرحلة ٢: هيا تعد',
              ),

              // Stage 3: ٣. رتب واكتشف (center-right bridge & squirrel area)
              _buildStageHitArea(
                context: context,
                size: size,
                leftFactor: 0.50,
                topFactor: 0.50,
                widthFactor: 0.28,
                heightFactor: 0.36,
                stageNumber: 3,
                semanticLabel: 'المرحلة ٣: رتب واكتشف',
              ),

              // Stage 4: ٤. العب واحسب (upper-right pond & bear area)
              _buildStageHitArea(
                context: context,
                size: size,
                leftFactor: 0.72,
                topFactor: 0.26,
                widthFactor: 0.26,
                heightFactor: 0.36,
                stageNumber: 4,
                semanticLabel: 'المرحلة ٤: العب واحسب',
              ),

              // Top-left sound/audio control button (shared)
              const SoundButtonOverlay(),
            ],
          ),
        ),
      ),
    );
  }
}