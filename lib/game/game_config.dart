/// All gameplay tuning lives here, in the 360x720 design space.
abstract final class GameConfig {
  static const double width = 360;
  static const double height = 720;
  static const double groundHeight = 120;
  static const double groundTop = height - groundHeight;

  static const double birdX = 50;
  static const double birdWidth = 34 * 0.95;
  static const double birdHeight = 24 * 0.95;
  static const double birdHitboxInset = 2;

  static const double gravity = 600;
  static const double flapVelocity = -280;
  static const double flapDuration = 0.3;
  static const double fallAngleDuration = 0.9;
  static const double flapAngle = -23 * 3.141592653589793 / 180;
  static const double diveAngle = 3.141592653589793 / 2;

  static const double pipeWidth = 65;
  static const double pipeHeight = 400;
  static const double pipeGap = 125;
  static const double pipeSpacing = 195;
  static const double pipeSpeed = 130;
  static const double groundSpeed = 180;
  static const double gapMin = 100;
  static const double gapMax = 400;
  static const int pipeCount = 3;

  static const double readyCenterY = (height - groundHeight) / 2;
  static const double readyAmplitude = 30;
  static const double readyPeriod = 1.0;

  static const double wingPeriodFlap = 0.2;
  static const double wingPeriodFall = 2.0;
  static const double gameOverDuration = 3.0;
}
