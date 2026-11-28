import 'package:flutter/material.dart';
import 'package:num_adventure/core/audio/audio_service.dart';
import 'package:num_adventure/features/home/presentation/home_screen.dart';
import 'package:num_adventure/features/world_map/presentation/world_map_screen.dart';
import 'package:flutter/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await AudioService.instance.init();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Cairo',
        fontFamilyFallback: const ['Tajawal', 'sans-serif'],
      ),
      home: Builder(
        builder: (context) => HomeScreen(
          onStartPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const WorldMapScreen(),
              ),
            );
          },
        ),
      ),
    );
  }
}
