import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_survey_app/core/math/calibration.dart';
import 'package:wifi_survey_app/core/errors/app_exceptions.dart';
import 'package:wifi_survey_app/domain/entities/calibration_point.dart';

void main() {
  group('CalibrationEngine - Affine', () {
    test('computes identity-like affine for aligned points', () {
      // Image coords = real coords → should produce ~identity transform
      final points = [
        const CalibrationPoint(id: '1', imageX: 0, imageY: 0, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 10, imageY: 0, realX: 10, realY: 0),
        const CalibrationPoint(id: '3', imageX: 0, imageY: 10, realX: 0, realY: 10),
        const CalibrationPoint(id: '4', imageX: 10, imageY: 10, realX: 10, realY: 10),
      ];

      final result = CalibrationEngine.computeAffine(points);

      expect(result.isHomographic, false);
      expect(result.residualError, lessThan(0.01));

      // Transform a known point
      final (rx, ry) = CalibrationEngine.imageToReal(result.transformMatrix, 5, 5);
      expect(rx, closeTo(5.0, 0.01));
      expect(ry, closeTo(5.0, 0.01));
    });

    test('computes affine with scale and translation', () {
      // Image pixels at 100px/m, origin offset (50,50)px → real at (0,0)m
      // real = (image - 50) / 100
      final points = [
        const CalibrationPoint(id: '1', imageX: 50, imageY: 50, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 150, imageY: 50, realX: 1, realY: 0),
        const CalibrationPoint(id: '3', imageX: 50, imageY: 150, realX: 0, realY: 1),
        const CalibrationPoint(id: '4', imageX: 150, imageY: 150, realX: 1, realY: 1),
      ];

      final result = CalibrationEngine.computeAffine(points);

      expect(result.residualError, lessThan(0.01));

      final (rx, ry) = CalibrationEngine.imageToReal(result.transformMatrix, 100, 100);
      expect(rx, closeTo(0.5, 0.01));
      expect(ry, closeTo(0.5, 0.01));
    });

    test('throws InsufficientPointsException with fewer than 3 points', () {
      final points = [
        const CalibrationPoint(id: '1', imageX: 0, imageY: 0, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 10, imageY: 0, realX: 10, realY: 0),
      ];

      expect(
        () => CalibrationEngine.computeAffine(points),
        throwsA(isA<InsufficientPointsException>()),
      );
    });

    test('ignores points without real coordinates', () {
      final points = [
        const CalibrationPoint(id: '1', imageX: 0, imageY: 0, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 10, imageY: 0, realX: 10, realY: 0),
        const CalibrationPoint(id: '3', imageX: 0, imageY: 10, realX: 0, realY: 10),
        const CalibrationPoint(id: 'no-real', imageX: 5, imageY: 5), // no real coords
      ];

      final result = CalibrationEngine.computeAffine(points);
      expect(result.residualError, lessThan(0.01));
    });
  });

  group('CalibrationEngine - Homography', () {
    test('computes homography for perspective-like transform', () {
      final points = [
        const CalibrationPoint(id: '1', imageX: 0, imageY: 0, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 100, imageY: 0, realX: 10, realY: 0),
        const CalibrationPoint(id: '3', imageX: 0, imageY: 100, realX: 0, realY: 10),
        const CalibrationPoint(id: '4', imageX: 100, imageY: 100, realX: 10, realY: 10),
      ];

      final result = CalibrationEngine.computeHomography(points);

      expect(result.isHomographic, true);
      expect(result.residualError, lessThan(0.1));

      final (rx, ry) = CalibrationEngine.imageToReal(result.transformMatrix, 50, 50);
      expect(rx, closeTo(5.0, 0.1));
      expect(ry, closeTo(5.0, 0.1));
    });

    test('throws with fewer than 4 points', () {
      final points = [
        const CalibrationPoint(id: '1', imageX: 0, imageY: 0, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 10, imageY: 0, realX: 10, realY: 0),
        const CalibrationPoint(id: '3', imageX: 0, imageY: 10, realX: 0, realY: 10),
      ];

      expect(
        () => CalibrationEngine.computeHomography(points),
        throwsA(isA<InsufficientPointsException>()),
      );
    });
  });

  group('CalibrationEngine - imageToReal / realToImage', () {
    test('round-trip image→real→image', () {
      final points = [
        const CalibrationPoint(id: '1', imageX: 0, imageY: 0, realX: 0, realY: 0),
        const CalibrationPoint(id: '2', imageX: 100, imageY: 0, realX: 5, realY: 0),
        const CalibrationPoint(id: '3', imageX: 0, imageY: 100, realX: 0, realY: 5),
        const CalibrationPoint(id: '4', imageX: 100, imageY: 100, realX: 5, realY: 5),
      ];

      final result = CalibrationEngine.computeAffine(points);
      final matrix = result.transformMatrix;

      final (rx, ry) = CalibrationEngine.imageToReal(matrix, 60, 40);
      final imgResult = CalibrationEngine.realToImage(matrix, rx, ry);

      expect(imgResult, isNotNull);
      expect(imgResult!.$1, closeTo(60, 0.1));
      expect(imgResult.$2, closeTo(40, 0.1));
    });
  });
}
