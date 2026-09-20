import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/splash_screen.dart';
import 'services/game_state.dart';
import 'services/audio_service.dart';
import 'screens/endless_way_game_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GameState.instance.load();
  runApp(
    ChangeNotifierProvider<GameState>.value(
      value: GameState.instance,
      child: const ESP32PuzzleLab(),
    ),
  );
}

class ESP32PuzzleLab extends StatelessWidget {
  const ESP32PuzzleLab({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            AudioService.play('click.mp3');
          },
          child: child ?? const SizedBox(),
        );
      },
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/endless_way': (context) => const EndlessWayGameScreen(),
      },
    );
  }
}
