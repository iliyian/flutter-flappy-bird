import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'game_assets.dart';
import 'game_config.dart';
import 'game_controller.dart';
import 'game_model.dart';

class GamePainter extends CustomPainter {
  GamePainter({required this.controller, required this.assets})
      : super(repaint: controller.revision);

  final GameController controller;
  final GameAssets assets;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / GameConfig.width;
    canvas.save();
    canvas.scale(scale);

    final model = controller.model;
    final paint = Paint()..filterQuality = FilterQuality.none;

    _draw(
      canvas,
      assets.background,
      const Rect.fromLTWH(0, 0, GameConfig.width, GameConfig.height),
      paint,
    );

    if (model.phase != GamePhase.ready) {
      for (final pipe in model.pipes) {
        _draw(
          canvas,
          assets.pipeUp,
          Rect.fromLTWH(
            pipe.x,
            pipe.gapY - GameConfig.pipeHeight,
            GameConfig.pipeWidth,
            GameConfig.pipeHeight,
          ),
          paint,
        );
        _draw(
          canvas,
          assets.pipeDown,
          Rect.fromLTWH(
            pipe.x,
            pipe.gapY + GameConfig.pipeGap,
            GameConfig.pipeWidth,
            GameConfig.pipeHeight,
          ),
          paint,
        );
      }
    }

    _drawGround(canvas, model.groundScroll, paint);
    _drawBird(canvas, model, paint);

    canvas.restore();
  }

  void _drawGround(Canvas canvas, double scroll, Paint paint) {
    final offset = scroll % GameConfig.width;
    for (var i = -1; i <= 1; i++) {
      _draw(
        canvas,
        assets.ground,
        Rect.fromLTWH(
          i * GameConfig.width + offset,
          GameConfig.groundTop,
          GameConfig.width,
          GameConfig.groundHeight,
        ),
        paint,
      );
    }
  }

  void _drawBird(Canvas canvas, GameModel model, Paint paint) {
    final bird = model.bird;
    final frame = assets.birdFrames[bird.wingFrame.clamp(0, 2)];
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: GameConfig.birdWidth,
      height: GameConfig.birdHeight,
    );
    canvas.save();
    canvas.translate(
      GameConfig.birdX + GameConfig.birdWidth / 2,
      bird.y + GameConfig.birdHeight / 2,
    );
    canvas.rotate(bird.angle);
    canvas.drawImageRect(frame, _srcRect(frame), dst, paint);
    canvas.restore();
  }

  void _draw(Canvas canvas, ui.Image image, Rect dst, Paint paint) {
    canvas.drawImageRect(image, _srcRect(image), dst, paint);
  }

  Rect _srcRect(ui.Image image) {
    return Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) {
    return oldDelegate.controller != controller || oldDelegate.assets != assets;
  }
}
