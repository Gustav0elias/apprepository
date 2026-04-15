import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_survey_app/core/math/interpolation.dart';

void main() {
  group('IdwInterpolator', () {
    test('returns exact value when on a sample point', () {
      const interpolator = IdwInterpolator();
      final samples = [
        const SpatialSample(0, 0, -30),
        const SpatialSample(10, 0, -70),
        const SpatialSample(5, 5, -50),
      ];

      final result = interpolator.interpolate(0, 0, samples);
      expect(result, equals(-30));
    });

    test('returns null for empty samples', () {
      const interpolator = IdwInterpolator();
      final result = interpolator.interpolate(5, 5, []);
      expect(result, isNull);
    });

    test('interpolates between two points', () {
      const interpolator = IdwInterpolator(power: 2.0);
      final samples = [
        const SpatialSample(0, 0, -30),
        const SpatialSample(10, 0, -70),
      ];

      // Midpoint should be influenced equally → -50
      final mid = interpolator.interpolate(5, 0, samples);
      expect(mid, closeTo(-50.0, 0.01));
    });

    test('closer point has more influence', () {
      const interpolator = IdwInterpolator(power: 2.0);
      final samples = [
        const SpatialSample(0, 0, -30),
        const SpatialSample(10, 0, -90),
      ];

      // At x=2, closer to (-30) → result should be closer to -30 (less negative)
      final result = interpolator.interpolate(2, 0, samples);
      expect(result!, greaterThan(-90));
      expect(result, lessThan(-30));
      expect(result, greaterThan(-50)); // biased toward -30 (closer)
    });

    test('respects maxRadius', () {
      const interpolator = IdwInterpolator(maxRadius: 5.0);
      final samples = [
        const SpatialSample(0, 0, -30),
        const SpatialSample(100, 0, -90),
      ];

      // At x=3, only sample at (0,0) is within radius 5
      final result = interpolator.interpolate(3, 0, samples);
      expect(result, closeTo(-30, 0.01));
    });

    test('returns null when all samples are beyond maxRadius', () {
      const interpolator = IdwInterpolator(maxRadius: 1.0);
      final samples = [
        const SpatialSample(10, 10, -50),
      ];

      final result = interpolator.interpolate(0, 0, samples);
      expect(result, isNull);
    });
  });

  group('HeatmapGenerator', () {
    test('generates grid with correct dimensions', () {
      final generator = const HeatmapGenerator(
        interpolator: IdwInterpolator(),
      );

      final samples = [
        const SpatialSample(0, 0, -40),
        const SpatialSample(5, 5, -60),
      ];

      final grid = generator.generateGrid(
        originX: 0,
        originY: 0,
        width: 10,
        height: 10,
        cellSize: 2.0,
        samples: samples,
      );

      expect(grid.length, equals(5));         // 10/2 = 5 rows
      expect(grid.first.length, equals(5));   // 10/2 = 5 cols
    });

    test('all cells are populated when samples exist', () {
      final generator = const HeatmapGenerator(
        interpolator: IdwInterpolator(),
      );

      final samples = [
        const SpatialSample(2.5, 2.5, -50),
      ];

      final grid = generator.generateGrid(
        originX: 0,
        originY: 0,
        width: 5,
        height: 5,
        cellSize: 1.0,
        samples: samples,
      );

      for (final row in grid) {
        for (final val in row) {
          expect(val, isNotNull);
        }
      }
    });
  });

  group('HeatmapGenerator.boundingBox', () {
    test('computes correct bounding box', () {
      final samples = [
        const SpatialSample(2, 3, -40),
        const SpatialSample(8, 1, -60),
        const SpatialSample(5, 7, -50),
      ];

      final box = HeatmapGenerator.boundingBox(samples, padding: 1.0);

      expect(box.minX, equals(1.0));   // 2 - 1
      expect(box.minY, equals(0.0));   // 1 - 1
      expect(box.maxX, equals(9.0));   // 8 + 1
      expect(box.maxY, equals(8.0));   // 7 + 1
    });

    test('returns default box for empty samples', () {
      final box = HeatmapGenerator.boundingBox([]);
      expect(box.minX, equals(0));
      expect(box.minY, equals(0));
      expect(box.maxX, equals(1));
      expect(box.maxY, equals(1));
    });
  });
}
