import 'package:flappy_bird/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import 'game/game_assets.dart';
import 'game/game_config.dart';
import 'game/game_controller.dart';
import 'game/game_model.dart';
import 'game/game_painter.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  late final GameController _controller;
  late final Ticker _ticker;
  GameAssets? _assets;
  Duration? _lastElapsed;

  @override
  void initState() {
    super.initState();
    FlappyBird.gameovering = false;

    _controller = GameController(
      best: best,
      onScore: _persistScore,
      onGameOver: () => FlappyBird.gameovering = true,
      onSound: (sound) => FlappyBird.music.play(sound),
    );

    _ticker = createTicker(_onTick)..start();
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    final assets = await GameAssets.load(
      scene: backgroundScene,
      birdColor: birdColor,
    );
    if (!mounted) {
      assets.dispose();
      return;
    }
    setState(() => _assets = assets);
  }

  void _persistScore(int value) {
    score = value;
    if (value > best) {
      best = value;
      newBest = true;
      prefs.setInt('best', best);
    }
    prefs.setInt('score', value);
  }

  void _onTick(Duration elapsed) {
    final previous = _lastElapsed;
    _lastElapsed = elapsed;
    if (previous == null) return;

    final dt =
        (elapsed - previous).inMicroseconds / Duration.microsecondsPerSecond;
    _controller.update(dt);

    if (_controller.settled && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _resumeTicker() {
    _lastElapsed = null;
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTap() {
    _resumeTicker();
    _controller.flap();
  }

  void _restart() {
    FlappyBird.gameovering = false;
    score = 0;
    newBest = false;
    _controller.restart();
    _resumeTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = _assets;
    if (assets == null) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: GamePainter(controller: _controller, assets: assets),
            ),
          ),
          ValueListenableBuilder<GameHud>(
            valueListenable: _controller.hud,
            builder: (context, hud, _) {
              return _Overlay(
                hud: hud,
                onRestart: _restart,
                onMenu: () => Navigator.of(context).pop(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay({
    required this.hud,
    required this.onRestart,
    required this.onMenu,
  });

  final GameHud hud;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (hud.phase == GamePhase.ready) ..._ready(),
        if (hud.phase == GamePhase.playing) _score(hud.score, big: true),
        if (hud.phase == GamePhase.gameOver) ..._gameOver(context),
      ],
    );
  }

  List<Widget> _ready() {
    return [
      Positioned(
        top: 140,
        left: 0,
        right: 0,
        child: Image.asset('assets/img/get-ready.png', scale: 0.9),
      ),
      Positioned(
        top: 160,
        left: 0,
        right: 0,
        child: Image.asset('assets/img/tutorial.png', scale: 0.8),
      ),
    ];
  }

  Widget _score(int value, {required bool big}) {
    return Positioned(
      top: 100,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: _digits(value, big: big),
      ),
    );
  }

  List<Widget> _gameOver(BuildContext context) {
    final elapsed = hud.gameOverElapsed;
    if (elapsed < 0.3) return const [];

    final t =
        ((elapsed - 0.3) / (GameConfig.gameOverDuration - 0.3)).clamp(0.0, 1.0);
    final fade = Curves.easeIn.transform(_interval(t, 0, 0.2));
    final boardTop = _lerp(
      720,
      260,
      Curves.easeOut.transform(_interval(t, 0.2, 0.5)),
    );
    final buttonsBottom = _lerp(
      0,
      150,
      Curves.easeOut.transform(_interval(t, 0.5, 0.7)),
    );
    final scoreValue =
        _lerp(-1, hud.score.toDouble(), _interval(t, 0.7, 0.85)).round();
    final bestValue =
        _lerp(-1, hud.best.toDouble(), _interval(t, 0.85, 1)).round();
    final medal = _medalFor(hud.score);
    final finished = t >= 0.98;

    return [
      Positioned(
        top: 120,
        left: 0,
        right: 0,
        child: Opacity(
          opacity: fade,
          child: Image.asset('assets/img/game-over.png', scale: 0.75),
        ),
      ),
      Positioned(
        top: boardTop,
        left: 0,
        right: 0,
        child: Image.asset('assets/img/score-board.png', scale: 0.75),
      ),
      Positioned(
        left: 30,
        bottom: buttonsBottom,
        child: _TapImage(
          asset: 'assets/img/ok-button.png',
          scale: 0.6,
          onTap: onRestart,
        ),
      ),
      Positioned(
        right: 30,
        bottom: buttonsBottom,
        child: _TapImage(
          asset: 'assets/img/menu-button.png',
          scale: 0.6,
          onTap: onMenu,
        ),
      ),
      if (scoreValue >= 0)
        Positioned(
          right: 50,
          top: 316,
          child: Row(children: _digits(scoreValue, big: false)),
        ),
      if (bestValue >= 0)
        Positioned(
          right: 50,
          top: 380,
          child: Row(children: _digits(bestValue, big: false)),
        ),
      if (medal != null && finished)
        Positioned(
          top: 330,
          left: 58,
          child: Image.asset('assets/img/$medal-medal.png', scale: 0.7),
        ),
      if (hud.newBest && finished)
        Positioned(
          right: 40,
          top: 370,
          child: Image.asset('assets/img/new-best.png', scale: 1.5),
        ),
    ];
  }

  List<Widget> _digits(int number, {required bool big}) {
    if (number < 0) return const [];
    return number
        .toString()
        .split('')
        .map(
          (digit) => Padding(
            padding: const EdgeInsets.all(1),
            child: Image.asset(
              'assets/img/$digit.png',
              scale: big ? 0.8 : 1.4,
            ),
          ),
        )
        .toList();
  }

  String? _medalFor(int value) {
    if (value < 3) return null;
    if (value < 10) return 'fe';
    if (value < 15) return 'cu';
    if (value < 25) return 'ag';
    return 'au';
  }

  double _interval(double t, double begin, double end) {
    if (t <= begin) return 0;
    if (t >= end) return 1;
    return (t - begin) / (end - begin);
  }

  double _lerp(double begin, double end, double t) {
    return begin + (end - begin) * t;
  }
}

class _TapImage extends StatelessWidget {
  const _TapImage({
    required this.asset,
    required this.scale,
    required this.onTap,
  });

  final String asset;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Image.asset(asset, scale: scale),
    );
  }
}
