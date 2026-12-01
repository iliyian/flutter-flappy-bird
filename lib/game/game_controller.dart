import 'package:flutter/foundation.dart';

import 'game_model.dart';

@immutable
class GameHud {
  const GameHud({
    required this.phase,
    required this.score,
    required this.best,
    required this.gameOverElapsed,
    required this.newBest,
  });

  final GamePhase phase;
  final int score;
  final int best;
  final double gameOverElapsed;
  final bool newBest;

  @override
  bool operator ==(Object other) {
    return other is GameHud &&
        other.phase == phase &&
        other.score == score &&
        other.best == best &&
        other.gameOverElapsed == gameOverElapsed &&
        other.newBest == newBest;
  }

  @override
  int get hashCode => Object.hash(phase, score, best, gameOverElapsed, newBest);
}

class GameController {
  GameController({
    required this.best,
    required this.onScore,
    required this.onGameOver,
    required this.onSound,
  }) {
    _syncHud();
  }

  final GameModel model = GameModel();
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  late final ValueNotifier<GameHud> hud = ValueNotifier<GameHud>(
    GameHud(
      phase: model.phase,
      score: model.score,
      best: best,
      gameOverElapsed: model.gameOverElapsed,
      newBest: false,
    ),
  );

  final void Function(int score) onScore;
  final void Function() onGameOver;
  final void Function(String sound) onSound;

  int best;
  bool _newBest = false;

  bool get settled => model.settled;

  void update(double dt) {
    final previousScore = model.score;
    final previousPhase = model.phase;

    model.update(dt);
    revision.value++;

    if (model.score != previousScore) {
      onScore(model.score);
      onSound('score');
      if (model.score > best) {
        best = model.score;
        _newBest = true;
      }
    }

    if (model.phase != previousPhase && model.phase == GamePhase.gameOver) {
      onGameOver();
      onSound('hit');
      onSound('die');
    }

    _syncHud();
  }

  void flap() {
    if (model.phase == GamePhase.gameOver) return;
    model.flap();
    onSound('jump');
    revision.value++;
    _syncHud();
  }

  void restart() {
    model.reset();
    _newBest = false;
    revision.value++;
    _syncHud();
  }

  void _syncHud() {
    final next = GameHud(
      phase: model.phase,
      score: model.score,
      best: best,
      gameOverElapsed: model.gameOverElapsed,
      newBest: _newBest,
    );
    if (next != hud.value) hud.value = next;
  }

  void dispose() {
    revision.dispose();
    hud.dispose();
  }
}
