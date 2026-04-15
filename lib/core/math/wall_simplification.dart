import 'dart:math' as math;
import 'vector2d.dart';

/// Simplifies wall segments from AR scanning output into clean geometry.
class WallSimplifier {
  WallSimplifier._();

  /// Simplify a polyline using Ramer-Douglas-Peucker algorithm.
  static List<Vector2D> douglasPeucker(List<Vector2D> points, double epsilon) {
    if (points.length <= 2) return List.from(points);

    // Find the point with maximum distance from line start-end
    double maxDist = 0;
    int maxIdx = 0;
    final start = points.first;
    final end = points.last;

    for (int i = 1; i < points.length - 1; i++) {
      final dist = points[i].distanceToLineSegment(start, end);
      if (dist > maxDist) {
        maxDist = dist;
        maxIdx = i;
      }
    }

    if (maxDist > epsilon) {
      final left = douglasPeucker(points.sublist(0, maxIdx + 1), epsilon);
      final right = douglasPeucker(points.sublist(maxIdx), epsilon);
      return [...left.sublist(0, left.length - 1), ...right];
    } else {
      return [start, end];
    }
  }

  /// Snap angles close to 90° multiples.
  /// For each segment, if the angle is within [tolerance] degrees of a
  /// 90° multiple, adjust the endpoint to make it exactly orthogonal.
  static List<(Vector2D, Vector2D)> snapToOrthogonal(
    List<(Vector2D, Vector2D)> segments, {
    double toleranceDegrees = 10.0,
  }) {
    final result = <(Vector2D, Vector2D)>[];
    for (final (start, end) in segments) {
      final delta = end - start;
      final angle = math.atan2(delta.y, delta.x);
      final degrees = angle * 180.0 / math.pi;

      // Snap to nearest 90° multiple
      final nearest90 = (degrees / 90.0).round() * 90.0;
      if ((degrees - nearest90).abs() <= toleranceDegrees) {
        final snappedAngle = nearest90 * math.pi / 180.0;
        final len = delta.length;
        final snappedEnd = start + Vector2D(
          math.cos(snappedAngle) * len,
          math.sin(snappedAngle) * len,
        );
        result.add((start, snappedEnd));
      } else {
        result.add((start, end));
      }
    }
    return result;
  }

  /// Merge segments that are collinear and close together.
  static List<(Vector2D, Vector2D)> mergeCollinearSegments(
    List<(Vector2D, Vector2D)> segments, {
    double distanceThreshold = 0.3,
    double angleThresholdDegrees = 5.0,
  }) {
    if (segments.length <= 1) return List.from(segments);

    final merged = <(Vector2D, Vector2D)>[];
    var current = segments[0];

    for (int i = 1; i < segments.length; i++) {
      final next = segments[i];
      final (cs, ce) = current;
      final (ns, ne) = next;

      final dir1 = (ce - cs).normalized;
      final dir2 = (ne - ns).normalized;
      final angleDiff = (dir1.angleTo(dir2) * 180 / math.pi).abs();
      final gap = cs.distanceTo(ns) < ce.distanceTo(ns)
          ? cs.distanceTo(ns)
          : ce.distanceTo(ns);

      if (angleDiff < angleThresholdDegrees && gap < distanceThreshold) {
        // Merge: extend current segment to cover both
        final allPoints = [cs, ce, ns, ne];
        final along = dir1;
        double minProj = double.infinity, maxProj = double.negativeInfinity;
        Vector2D minPt = cs, maxPt = ce;

        for (final pt in allPoints) {
          final proj = (pt - cs).dot(along);
          if (proj < minProj) {
            minProj = proj;
            minPt = pt;
          }
          if (proj > maxProj) {
            maxProj = proj;
            maxPt = pt;
          }
        }
        current = (minPt, maxPt);
      } else {
        merged.add(current);
        current = next;
      }
    }
    merged.add(current);
    return merged;
  }

  /// Full pipeline: simplify point cloud -> segments -> snap -> merge.
  static List<(Vector2D, Vector2D)> processArPoints(
    List<Vector2D> rawPoints, {
    double simplifyEpsilon = 0.1,
    double snapTolerance = 10.0,
    double mergeDistance = 0.3,
  }) {
    if (rawPoints.length < 2) return [];

    final simplified = douglasPeucker(rawPoints, simplifyEpsilon);

    // Convert to segments
    final segments = <(Vector2D, Vector2D)>[];
    for (int i = 0; i < simplified.length - 1; i++) {
      segments.add((simplified[i], simplified[i + 1]));
    }

    final snapped = snapToOrthogonal(segments, toleranceDegrees: snapTolerance);
    return mergeCollinearSegments(snapped, distanceThreshold: mergeDistance);
  }
}
