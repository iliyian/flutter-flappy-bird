import 'package:audioplayers/audioplayers.dart';

/// Reuses one player per sound instead of creating a new player on every tap.
class Music {
  final Map<String, AudioPlayer> _players = {};

  Future<void> play(String which) async {
    final player = _players.putIfAbsent(which, () => AudioPlayer());
    try {
      await player.stop();
      await player.play(AssetSource('msc/$which.wav'));
    } catch (_) {
      // Audio is best-effort; browsers may block it until a user gesture.
    }
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
