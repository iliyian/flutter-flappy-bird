# Flappy Bird

A Flutter/Flutter Web Flappy Bird clone with a pure-Dart game model.

## Structure

```
lib/
  game/
    game_config.dart     # all gameplay tuning in the 360x720 design space
    game_model.dart      # bird, pipes, physics, collision, scoring (no Flutter)
    game_controller.dart # HUD notifiers + game events
    game_assets.dart     # pre-decoded sprite images
    game_painter.dart    # CustomPainter for the world layer
  gamepage.dart          # game screen + overlays
  startpage.dart         # title screen
  main.dart              # app shell, responsive 360x720 scaling
  music.dart             # reusable audio player pool
test/
  game_model_test.dart   # model/collision/scoring tests
```

The game loop is a single `Ticker` driving `GameModel.update(dt)`. The world is
painted by one `CustomPainter` that listens to a revision notifier, so buttons
and overlays do not rebuild every frame. Collision uses logical coordinates and
a rotated AABB, independent of `BuildContext` / `RenderBox`.

## Run

```bash
flutter pub get
flutter run -d chrome
```

## Build web

```bash
./tool/build_web.sh <version>
```

The script builds with `--base-href /` and adds cache-busting query strings to
the loader and `main.dart.js`, because Cloudflare caches `.js` for a day. It
also unregisters stale service workers on load.

## Test

```bash
flutter test
flutter analyze
```
