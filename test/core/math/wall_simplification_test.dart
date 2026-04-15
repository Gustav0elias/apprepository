import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_survey_app/core/math/vector2d.dart';
import 'package:wifi_survey_app/core/math/wall_simplification.dart';

void main() {
  group('WallSimplifier.douglasPeucker', () {
    test('returns same points for 2-point line', () {
      final points = [const Vector2D(0, 0), const Vector2D(10, 0)];
      final result = WallSimplifier.douglasPeucker(points, 1.0);
      expect(result.length, equals(2));
    });

    test('simplifies collinear points to endpoints', () {
      final points = [
        const Vector2D(0, 0),
        const Vector2D(2, 0),
        const Vector2D(5, 0),
        const Vector2D(8, 0),
        const Vector2D(10, 0),
      ];

      final result = WallSimplifier.douglasPeucker(points, 0.1);
      expect(result.length, equals(2));
      expect(result.first.x, equals(0));
      expect(result.last.x, equals(10));
    });

    test('preserves corner in L-shaped path', () {
      final points = [
        const Vector2D(0, 0),
        const Vector2D(5, 0),
        const Vector2D(10, 0),
        const Vector2D(10, 5),
        const Vector2D(10, 10),
      ];

      final result = WallSimplifier.douglasPeucker(points, 0.1);
      // Should keep start, corner at (10,0), and end
      expect(result.length, equals(3));
      expect(result[1].x, closeTo(10, 0.01));
      expect(result[1].y, closeTo(0, 0.01));
    });

    test('handles empty and single point', () {
      expect(WallSimplifier.douglasPeucker([], 1.0), isEmpty);
      final single = [const Vector2D(1, 1)];
      expect(WallSimplifier.douglasPeucker(single, 1.0).length, equals(1));
    });
  });

  group('WallSimplifier.snapToOrthogonal', () {
    test('snaps near-horizontal segment to horizontal', () {
      final segments = [
        (const Vector2D(0, 0), const Vector2D(10, 0.5)), // ~2.9° off horizontal
      ];

      final result = WallSimplifier.snapToOrthogonal(segments, toleranceDegrees: 10);
      expect(result.length, equals(1));
      final (_, end) = result.first;
      expect(end.y, closeTo(0, 0.01)); // Should be snapped to y≈0
    });

    test('snaps near-vertical segment to vertical', () {
      final segments = [
        (const Vector2D(0, 0), const Vector2D(0.3, 10)), // ~1.7° off vertical
      ];

      final result = WallSimplifier.snapToOrthogonal(segments, toleranceDegrees: 10);
      final (_, end) = result.first;
      expect(end.x, closeTo(0, 0.01)); // Should be snapped to x≈0
    });

    test('does not snap segment at 45 degrees', () {
      final segments = [
        (const Vector2D(0, 0), const Vector2D(10, 10)), // 45°
      ];

      final result = WallSimplifier.snapToOrthogonal(segments, toleranceDegrees: 10);
      final (_, end) = result.first;
      expect(end.x, closeTo(10, 0.01));
      expect(end.y, closeTo(10, 0.01));
    });
  });

  group('WallSimplifier.mergeCollinearSegments', () {
    test('merges two collinear touching segments', () {
      final segments = [
        (const Vector2D(0, 0), const Vector2D(5, 0)),
        (const Vector2D(5, 0), const Vector2D(10, 0)),
      ];

      final result = WallSimplifier.mergeCollinearSegments(
        segments,
        distanceThreshold: 0.5,
        angleThresholdDegrees: 5,
      );

      expect(result.length, equals(1));
      final (start, end) = result.first;
      expect(start.x, closeTo(0, 0.01));
      expect(end.x, closeTo(10, 0.01));
    });

    test('does not merge perpendicular segments', () {
      final segments = [
        (const Vector2D(0, 0), const Vector2D(5, 0)),
        (const Vector2D(5, 0), const Vector2D(5, 5)),
      ];

      final result = WallSimplifier.mergeCollinearSegments(
        segments,
        distanceThreshold: 0.5,
        angleThresholdDegrees: 5,
      );

      expect(result.length, equals(2));
    });

    test('returns empty for empty input', () {
      expect(WallSimplifier.mergeCollinearSegments([]), isEmpty);
    });
  });

  group('WallSimplifier.processArPoints', () {
    test('processes L-shaped noisy path into clean segments', () {
      // Simulate noisy points along two walls forming an L
      final points = <Vector2D>[];
      // Horizontal wall from (0,0) to (10,0) with noise
      for (double x = 0; x <= 10; x += 0.5) {
        points.add(Vector2D(x, (x * 0.01) * (x % 2 == 0 ? 1 : -1))); // tiny noise
      }
      // Vertical wall from (10,0) to (10,8) with noise
      for (double y = 0; y <= 8; y += 0.5) {
        points.add(Vector2D(10 + (y * 0.01) * (y.toInt() % 2 == 0 ? 1 : -1), y));
      }

      final result = WallSimplifier.processArPoints(
        points,
        simplifyEpsilon: 0.2,
        snapTolerance: 10.0,
        mergeDistance: 0.5,
      );

      // Should produce at least 2 segments (horizontal + vertical)
      expect(result.length, greaterThanOrEqualTo(2));
    });

    test('returns empty for less than 2 points', () {
      expect(WallSimplifier.processArPoints([]), isEmpty);
      expect(WallSimplifier.processArPoints([const Vector2D(0, 0)]), isEmpty);
    });
  });
}
