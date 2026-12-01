import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Pre-decoded images for the world layer. Loaded once per game page.
class GameAssets {
  GameAssets({
    required this.background,
    required this.ground,
    required this.pipeUp,
    required this.pipeDown,
    required this.birdFrames,
  });

  final ui.Image background;
  final ui.Image ground;
  final ui.Image pipeUp;
  final ui.Image pipeDown;
  final List<ui.Image> birdFrames;

  static final Map<String, Future<GameAssets>> _cache = {};

  static Future<GameAssets> load({
    required String scene,
    required String birdColor,
  }) {
    final key = '$scene/$birdColor';
    return _cache.putIfAbsent(key, () => _load(scene, birdColor));
  }

  static Future<GameAssets> _load(String scene, String birdColor) async {
    final images = await Future.wait<ui.Image>([
      _loadImage('assets/img/background-city-$scene.png'),
      _loadImage('assets/img/ground.png'),
      _loadImage('assets/img/tube-upside-day.png'),
      _loadImage('assets/img/tube-downside-day.png'),
      _loadImage('assets/img/$birdColor-up-bird.png'),
      _loadImage('assets/img/$birdColor-even-bird.png'),
      _loadImage('assets/img/$birdColor-down-bird.png'),
    ]);

    return GameAssets(
      background: images[0],
      ground: images[1],
      pipeUp: images[2],
      pipeDown: images[3],
      birdFrames: [images[4], images[5], images[6]],
    );
  }

  static Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  void dispose() {
    background.dispose();
    ground.dispose();
    pipeUp.dispose();
    pipeDown.dispose();
    for (final image in birdFrames) {
      image.dispose();
    }
  }
}
