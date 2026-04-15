import 'dart:math' as math;
import 'matrix_utils.dart';
import '../../domain/entities/calibration_point.dart';

import '../errors/app_exceptions.dart';

/// Result of a calibration computation.
class CalibrationResult {
  final List<double> transformMatrix; // 3x3 row-major
  final bool isHomographic;
  final double residualError;
  final double scale;
  final double rotationDegrees;

  const CalibrationResult({
    required this.transformMatrix,
    required this.isHomographic,
    required this.residualError,
    required this.scale,
    required this.rotationDegrees,
  });
}

/// Spatial calibration engine using multiple reference points.
/// Supports affine (6-param) and homographic (8-param) transformations.
/// Uses least-squares fitting for robustness with many points.
class CalibrationEngine {
  CalibrationEngine._();

  /// Compute affine transformation from image coords to real coords.
  /// Requires at least 3 points with real coordinates (8+ recommended).
  /// The affine transform has 6 parameters: [a, b, tx, c, d, ty]
  /// where:
  ///   realX = a * imgX + b * imgY + tx
  ///   realY = c * imgX + d * imgY + ty
  static CalibrationResult computeAffine(List<CalibrationPoint> points) {
    final calibrated = points.where((p) => p.hasRealCoordinates).toList();
    if (calibrated.length < 3) {
      throw InsufficientPointsException(required: 3, provided: calibrated.length);
    }

    final n = calibrated.length;
    // Build system: A * params = b (overdetermined for n > 3)
    // For each point: [imgX, imgY, 1, 0, 0, 0] * [a,b,tx,c,d,ty]^T = realX
    //                 [0, 0, 0, imgX, imgY, 1]                       = realY
    final a = List<double>.filled(2 * n * 6, 0);
    final b = List<double>.filled(2 * n, 0);

    for (int i = 0; i < n; i++) {
      final p = calibrated[i];
      final row1 = 2 * i;
      final row2 = 2 * i + 1;

      a[row1 * 6 + 0] = p.imageX;
      a[row1 * 6 + 1] = p.imageY;
      a[row1 * 6 + 2] = 1;
      b[row1] = p.realX!;

      a[row2 * 6 + 3] = p.imageX;
      a[row2 * 6 + 4] = p.imageY;
      a[row2 * 6 + 5] = 1;
      b[row2] = p.realY!;
    }

    final params = MatrixUtils.solveLeastSquares(a, b, 2 * n, 6);
    if (params == null) throw const SingularMatrixException();

    // Build 3x3 matrix from affine params
    final matrix = [
      params[0], params[1], params[2],
      params[3], params[4], params[5],
      0.0, 0.0, 1.0,
    ];

    // Calculate residual error
    final error = _computeResidual(matrix, calibrated, false);

    // Extract scale and rotation
    final scale = math.sqrt(params[0] * params[0] + params[3] * params[3]);
    final rotation = math.atan2(params[3], params[0]) * 180 / math.pi;

    return CalibrationResult(
      transformMatrix: matrix,
      isHomographic: false,
      residualError: error,
      scale: scale,
      rotationDegrees: rotation,
    );
  }

  /// Compute homographic (projective) transformation.
  /// Requires at least 4 points (8+ recommended for robust fitting).
  /// Maps image coords to real coords correcting perspective distortion.
  /// The homography has 8 free parameters (h33 = 1):
  ///   realX = (h11*imgX + h12*imgY + h13) / (h31*imgX + h32*imgY + 1)
  ///   realY = (h21*imgX + h22*imgY + h23) / (h31*imgX + h32*imgY + 1)
  static CalibrationResult computeHomography(List<CalibrationPoint> points) {
    final calibrated = points.where((p) => p.hasRealCoordinates).toList();
    if (calibrated.length < 4) {
      throw InsufficientPointsException(required: 4, provided: calibrated.length);
    }

    final n = calibrated.length;
    // DLT: 2n x 8 system
    final a = List<double>.filled(2 * n * 8, 0);
    final b = List<double>.filled(2 * n, 0);

    for (int i = 0; i < n; i++) {
      final p = calibrated[i];
      final ix = p.imageX, iy = p.imageY;
      final rx = p.realX!, ry = p.realY!;
      final row1 = 2 * i;
      final row2 = 2 * i + 1;

      // Row for X: [ix, iy, 1, 0, 0, 0, -rx*ix, -rx*iy] = rx
      a[row1 * 8 + 0] = ix;
      a[row1 * 8 + 1] = iy;
      a[row1 * 8 + 2] = 1;
      a[row1 * 8 + 6] = -rx * ix;
      a[row1 * 8 + 7] = -rx * iy;
      b[row1] = rx;

      // Row for Y: [0, 0, 0, ix, iy, 1, -ry*ix, -ry*iy] = ry
      a[row2 * 8 + 3] = ix;
      a[row2 * 8 + 4] = iy;
      a[row2 * 8 + 5] = 1;
      a[row2 * 8 + 6] = -ry * ix;
      a[row2 * 8 + 7] = -ry * iy;
      b[row2] = ry;
    }

    final params = MatrixUtils.solveLeastSquares(a, b, 2 * n, 8);
    if (params == null) throw const SingularMatrixException();

    final matrix = [
      params[0], params[1], params[2],
      params[3], params[4], params[5],
      params[6], params[7], 1.0,
    ];

    final error = _computeResidual(matrix, calibrated, true);
    final scale = math.sqrt(params[0] * params[0] + params[3] * params[3]);
    final rotation = math.atan2(params[3], params[0]) * 180 / math.pi;

    return CalibrationResult(
      transformMatrix: matrix,
      isHomographic: true,
      residualError: error,
      scale: scale,
      rotationDegrees: rotation,
    );
  }

  /// Auto-select best transform: try affine first, then homography if error is large.
  static CalibrationResult computeBest(
    List<CalibrationPoint> points, {
    double homographyThreshold = 2.0,
  }) {
    final calibrated = points.where((p) => p.hasRealCoordinates).toList();
    if (calibrated.length < 8) {
      throw InsufficientPointsException(required: 8, provided: calibrated.length);
    }

    final affine = computeAffine(points);

    // If affine residual is small, use it; otherwise try homography
    if (affine.residualError < homographyThreshold) return affine;

    final homographic = computeHomography(points);
    return homographic.residualError < affine.residualError ? homographic : affine;
  }

  /// Convert image coordinates to real-world coordinates using calibration matrix.
  static (double, double) imageToReal(List<double> matrix, double imgX, double imgY) {
    return MatrixUtils.transformPoint(matrix, imgX, imgY);
  }

  /// Convert real-world coordinates back to image coordinates (inverse transform).
  static (double, double)? realToImage(List<double> matrix, double realX, double realY) {
    final inv = MatrixUtils.inverse3x3(matrix);
    if (inv == null) return null;
    return MatrixUtils.transformPoint(inv, realX, realY);
  }

  /// Compute RMS residual error.
  static double _computeResidual(
    List<double> matrix,
    List<CalibrationPoint> points,
    bool isHomographic,
  ) {
    double sumSq = 0;
    for (final p in points) {
      final (tx, ty) = MatrixUtils.transformPoint(matrix, p.imageX, p.imageY);
      final dx = tx - p.realX!;
      final dy = ty - p.realY!;
      sumSq += dx * dx + dy * dy;
    }
    return math.sqrt(sumSq / points.length);
  }
}
