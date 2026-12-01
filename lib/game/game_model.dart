import 'dart:math';

import 'game_config.dart';

enum GamePhase { ready, playing, gameOver }

/// Axis-aligned rectangle in the 360x720 design space.
class GameRect {
  const GameRect(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool overlaps(GameRect other) =>
      left < other.right &&
      right > other.left &&
      top < other.bottom &&
      bottom > other.top;

  GameRect deflate(double amount) =>
      GameRect(left + amount, top + amount, right - amount, bottom - amount);
}

class BirdState {
  double y = GameConfig.readyCenterY;
  double velocity = 0;
  double angle = 0;
  int wingFrame = 0;

  double get x => GameConfig.birdX;
  double get width => GameConfig.birdWidth;
  double get height => GameConfig.birdHeight;
}

class PipePair {
  PipePair({required this.x, required this.gapY});

  double x;
  double gapY;
  bool scored = false;

  GameRect get upper => GameRect(
        x,
        gapY - GameConfig.pipeHeight,
        x + GameConfig.pipeWidth,
        gapY,
      );

  GameRect get lower => GameRect(
        x,
        gapY + GameConfig.pipeGap,
        x + GameConfig.pipeWidth,
        gapY + GameConfig.pipeGap + GameConfig.pipeHeight,
      );
}

/// Pure Dart game state. No Flutter imports, so it can be unit tested.
class GameModel {
  GameModel({Random? random}) : _random = random ?? Random() {
    reset();
  }

  final Random _random;
  final BirdState bird = BirdState();
  final List<PipePair> pipes = <PipePair>[];

  GamePhase phase = GamePhase.ready;
  int score = 0;
  double time = 0;
  double groundScroll = 0;
  double gameOverElapsed = 0;

  bool _flapPhase = false;
  double _flapTimer = 0;

  bool get isGameOver => phase == GamePhase.gameOver;

  bool get landed =>
      phase == GamePhase.gameOver &&
      bird.y >= GameConfig.groundTop - GameConfig.birdHeight - 0.1;

  bool get settled =>
      isGameOver && landed && gameOverElapsed >= GameConfig.gameOverDuration;

  void reset() {
    phase = GamePhase.ready;
    score = 0;
    time = 0;
    groundScroll = 0;
    gameOverElapsed = 0;
    _flapPhase = false;
    _flapTimer = 0;

    bird
      ..y = GameConfig.readyCenterY
      ..velocity = 0
      ..angle = 0
      ..wingFrame = 0;

    pipes
      ..clear()
      ..addAll(List<PipePair>.generate(GameConfig.pipeCount, (index) {
        return PipePair(
          x: 130 + index * GameConfig.pipeSpacing,
          gapY: _randomGap(),
        );
      }));
  }

  void flap() {
    if (phase == GamePhase.gameOver) return;
    if (phase == GamePhase.ready) phase = GamePhase.playing;
    bird.velocity = GameConfig.flapVelocity;
    _flapPhase = true;
    _flapTimer = GameConfig.flapDuration;
  }

  void update(double dt) {
    if (dt <= 0) return;
    // Keep one frame from teleporting through a pipe after a long pause.
    final step = dt.clamp(0.0, 0.05).toDouble();
    time += step;

    switch (phase) {
      case GamePhase.ready:
        _updateReady(step);
        break;
      case GamePhase.playing:
        _updatePlaying(step);
        break;
      case GamePhase.gameOver:
        _updateGameOver(step);
        break;
    }
  }

  void _updateReady(double dt) {
    bird.y = GameConfig.readyCenterY +
        sin(time * 2 * pi / GameConfig.readyPeriod) * GameConfig.readyAmplitude;
    bird.angle = 0;
    bird.wingFrame = _wingFrame(0.5);
    _scrollGround(dt);
  }

  void _updatePlaying(double dt) {
    _movePipes(dt);
    _scrollGround(dt);

    if (_flapPhase) {
      _flapTimer -= dt;
      bird.velocity += GameConfig.gravity * dt;
      bird.y += bird.velocity * dt;
      bird.angle = _approach(
        bird.angle,
        GameConfig.flapAngle,
        dt / GameConfig.flapDuration,
      );
      if (_flapTimer <= 0) {
        _flapPhase = false;
        bird.velocity = 0;
      }
    } else {
      bird.velocity += GameConfig.gravity * dt;
      bird.y += bird.velocity * dt;
      bird.angle = _approach(
        bird.angle,
        GameConfig.diveAngle,
        dt / GameConfig.fallAngleDuration,
      );
    }

    bird.wingFrame = _wingFrame(
      _flapPhase ? GameConfig.wingPeriodFlap : GameConfig.wingPeriodFall,
    );

    if (_collides()) {
      _startGameOver();
      return;
    }

    for (final pipe in pipes) {
      if (!pipe.scored && pipe.x + GameConfig.pipeWidth < GameConfig.birdX) {
        pipe.scored = true;
        score++;
      }
    }
  }

  void _updateGameOver(double dt) {
    gameOverElapsed = min(gameOverElapsed + dt, GameConfig.gameOverDuration);

    if (!landed) {
      bird.velocity += GameConfig.gravity * dt;
      bird.y += bird.velocity * dt;
      const floor = GameConfig.groundTop - GameConfig.birdHeight;
      if (bird.y >= floor) {
        bird.y = floor;
        bird.velocity = 0;
      }
    }
    bird.angle = GameConfig.diveAngle;
    bird.wingFrame = 1;
  }

  void _movePipes(double dt) {
    for (final pipe in pipes) {
      pipe.x -= GameConfig.pipeSpeed * dt;
      if (pipe.x + GameConfig.pipeWidth < 0) {
        final rightmost = pipes.map((item) => item.x).reduce(max);
        pipe
          ..x = rightmost + GameConfig.pipeSpacing
          ..gapY = _randomGap()
          ..scored = false;
      }
    }
  }

  void _scrollGround(double dt) {
    groundScroll =
        (groundScroll + GameConfig.groundSpeed * dt) % GameConfig.width;
  }

  double _randomGap() =>
      GameConfig.gapMin +
      _random.nextDouble() * (GameConfig.gapMax - GameConfig.gapMin);

  int _wingFrame(double period) {
    final phase = (time % period) / period;
    final triangle = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    return (triangle * 2).round().clamp(0, 2).toInt();
  }

  double _approach(double current, double target, double amount) {
    final t = amount.clamp(0.0, 1.0);
    return current + (target - current) * t;
  }

  bool _collides() {
    final hitbox = birdHitbox;
    const ground = GameRect(
      0,
      GameConfig.groundTop,
      GameConfig.width,
      GameConfig.height,
    );
    if (hitbox.overlaps(ground)) return true;
    for (final pipe in pipes) {
      if (hitbox.overlaps(pipe.upper) || hitbox.overlaps(pipe.lower)) {
        return true;
      }
    }
    return false;
  }

  void _startGameOver() {
    phase = GamePhase.gameOver;
    gameOverElapsed = 0;
    bird
      ..velocity = 0
      ..angle = GameConfig.diveAngle
      ..wingFrame = 1;
  }

  /// Rotated bird AABB, matching the visual sprite with a small inset.
  GameRect get birdHitbox {
    const halfW = GameConfig.birdWidth / 2;
    const halfH = GameConfig.birdHeight / 2;
    const centerX = GameConfig.birdX + halfW;
    final centerY = bird.y + halfH;
    final cosA = cos(bird.angle);
    final sinA = sin(bird.angle);

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final (dx, dy) in <(double, double)>[
      (-halfW, -halfH),
      (halfW, -halfH),
      (-halfW, halfH),
      (halfW, halfH),
    ]) {
      final x = centerX + dx * cosA - dy * sinA;
      final y = centerY + dx * sinA + dy * cosA;
      minX = min(minX, x);
      minY = min(minY, y);
      maxX = max(maxX, x);
      maxY = max(maxY, y);
    }

    return GameRect(minX, minY, maxX, maxY).deflate(GameConfig.birdHitboxInset);
  }
}
