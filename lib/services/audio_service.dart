import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'game_state.dart';

class AudioService {
  AudioService._();

  static final Map<String, AudioPlayer> _players = {};
  static final Map<String, DateTime> _lastPlayed = {};

  /// Play a sound effect from the assets/sounds/ directory.
  static Future<void> play(String fileName) async {
    if (fileName == 'click.mp3') return;
    if (!GameState.instance.soundEnabled) return;

    // Throttle click.mp3 to avoid double-triggering when global listener fires
    final now = DateTime.now();
    if (fileName == 'click.mp3') {
      final last = _lastPlayed[fileName];
      if (last != null && now.difference(last).inMilliseconds < 100) {
        return;
      }
      _lastPlayed[fileName] = now;
    }

    try {
      final player = AudioPlayer();
      await player.setVolume(1.0);
      await player.play(AssetSource('sounds/$fileName'));
      player.onPlayerComplete.listen((_) {
        player.dispose();
      });
    } catch (e) {
      // Quietly log audio errors so they don't crash the simulation
      debugPrint('AudioService error playing $fileName: $e');
    }
  }

  /// Dispose all playing sound players on shutdown.
  static void dispose() {
    for (final player in _players.values) {
      player.dispose();
    }
    _players.clear();
  }
}
