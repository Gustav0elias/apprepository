class AppConstants {
  AppConstants._();

  static const String appName = 'Wi-Fi Survey';
  static const String appVersion = '1.0.0';

  // Calibration
  static const int minCalibrationPoints = 8;

  // Signal quality thresholds (dBm)
  static const int signalExcellent = -50;
  static const int signalGood = -60;
  static const int signalFair = -70;
  static const int signalWeak = -80;

  // Heatmap defaults
  static const double defaultIdwPower = 2.0;
  static const double defaultIdwRadius = 15.0;
  static const double defaultCellSize = 0.25;

  // Survey
  static const double defaultAutoCollectDistance = 1.0;

  // Editor
  static const double snapAngleDegrees = 5.0;
  static const double snapDistancePixels = 15.0;
  static const double defaultWallThickness = 0.15;
  static const int maxUndoHistory = 50;
}
