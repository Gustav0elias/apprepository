import '../../core/math/calibration.dart';
import '../entities/calibration_point.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exceptions.dart';

class CalibrateFloorPlan {
  CalibrationResult execute(
    List<CalibrationPoint> points, {
    bool forceHomography = false,
  }) {
    final withCoords = points.where((p) => p.hasRealCoordinates).toList();
    if (withCoords.length < AppConstants.minCalibrationPoints) {
      throw InsufficientPointsException(
        required: AppConstants.minCalibrationPoints,
        provided: withCoords.length,
      );
    }

    if (forceHomography) {
      return CalibrationEngine.computeHomography(points);
    }
    return CalibrationEngine.computeBest(points);
  }
}
