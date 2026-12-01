import 'package:flutter_test/flutter_test.dart';
import 'package:flappy_bird/game/game_config.dart';
import 'package:flappy_bird/game/game_model.dart';

void main() {
  test('starts ready with three pipes and a bobbing bird', () {
    final model = GameModel();

    expect(model.phase, GamePhase.ready);
    expect(model.pipes.length, GameConfig.pipeCount);
    expect(model.score, 0);

    final startY = model.bird.y;
    for (var i = 0; i < 15; i++) {
      model.update(1 / 60);
    }
    expect(model.bird.y, isNot(startY));
    expect(model.phase, GamePhase.ready);
  });

  test('flap starts the game and gives the bird upward velocity', () {
    final model = GameModel();
    model.flap();

    expect(model.phase, GamePhase.playing);
    expect(model.bird.velocity, lessThan(0));
  });

  test('pipes move left and ground scrolls', () {
    final model = GameModel()..flap();
    final pipeX = model.pipes.first.x;
    final ground = model.groundScroll;

    model.update(0.1);

    expect(model.pipes.first.x, lessThan(pipeX));
    expect(model.groundScroll, isNot(ground));
  });

  test('hitting the ground ends the run', () {
    final model = GameModel()..flap();
    model.bird.y = GameConfig.groundTop - 1;

    model.update(1 / 60);

    expect(model.phase, GamePhase.gameOver);
  });

  test('passing a pipe scores once', () {
    final model = GameModel()..flap();
    final pipe = model.pipes.first;
    pipe
      ..x = GameConfig.birdX - GameConfig.pipeWidth - 1
      ..scored = false;

    model.update(1 / 60);
    expect(model.score, 1);

    model.update(1 / 60);
    expect(model.score, 1);
  });

  test('a pipe recycles to the right with a fresh gap', () {
    final model = GameModel()..flap();
    final pipe = model.pipes.first;
    pipe.x = -GameConfig.pipeWidth - 1;

    model.update(1 / 60);

    expect(pipe.x, greaterThan(GameConfig.width));
    expect(pipe.gapY, inInclusiveRange(GameConfig.gapMin, GameConfig.gapMax));
    expect(pipe.scored, isFalse);
  });

  test('game over settles after the fall and overlay window', () {
    final model = GameModel()..flap();
    model.bird.y = GameConfig.groundTop - 1;
    model.update(1 / 60);
    expect(model.phase, GamePhase.gameOver);

    for (var i = 0; i < 240; i++) {
      model.update(1 / 60);
    }

    expect(model.landed, isTrue);
    expect(model.settled, isTrue);
  });

  test('rotated bird hitbox is an AABB around the sprite', () {
    final model = GameModel();
    model.bird.angle = 0;
    final flat = model.birdHitbox;
    model.bird.angle = GameConfig.diveAngle;
    final rotated = model.birdHitbox;

    expect(flat.right - flat.left, greaterThan(flat.bottom - flat.top));
    expect(rotated.bottom - rotated.top, greaterThan(rotated.right - rotated.left));
  });
}
