import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_state.dart';

class LevelHUD extends StatelessWidget {
  const LevelHUD({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState>(
      builder: (context, gs, child) {
        final minutes = (gs.secondsRemaining / 60).floor().toString().padLeft(2, '0');
        final seconds = (gs.secondsRemaining % 60).toString().padLeft(2, '0');
        final lives = gs.currentLives;

        // Visual warning if time is running low (e.g. less than 30 seconds)
        final bool isTimeLow = gs.secondsRemaining < 30;
        final bool blinkVisible = !isTimeLow || (gs.secondsRemaining % 2 == 0);
        final Color timerColor = isTimeLow
            ? (blinkVisible ? Colors.redAccent : Colors.redAccent.withValues(alpha: 0.15))
            : Colors.cyanAccent;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Timer Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: timerColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: timerColor.withValues(alpha: 0.4), width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(
                    isTimeLow ? Icons.hourglass_bottom : Icons.hourglass_empty,
                    color: timerColor,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$minutes:$seconds',
                    style: TextStyle(
                      color: timerColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Lives Badge (Hearts)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4), width: 1.5),
              ),
              child: Row(
                children: List.generate(3, (index) {
                  final bool active = index < lives;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Icon(
                      active ? Icons.favorite : Icons.favorite_border,
                      color: active ? Colors.redAccent : Colors.white24,
                      size: 16,
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}
