import 'dart:math' as math;


/// Spatial interpolation algorithms for generating continuous heatmaps
/// from discrete measurement points.
abstract class SpatialInterpolator {
  double? interpolate(double x, double y, List<SpatialSample> samples);
}

class SpatialSample {
  final double x;
  final double y;
  final double value;

  const SpatialSample(this.x, this.y, this.value);
}

/// Inverse Distance Weighting interpolation.
/// P(x) = Σ(wi * vi) / Σ(wi)  where wi = 1 / d(x, xi)^p
class IdwInterpolator implements SpatialInterpolator {
  final double power;
  final double maxRadius;
  final double epsilon;

  const IdwInterpolator({
    this.power = 2.0,
    this.maxRadius = double.infinity,
    this.epsilon = 1e-10,
  });

  @override
  double? interpolate(double x, double y, List<SpatialSample> samples) {
    if (samples.isEmpty) return null;

    double weightedSum = 0;
    double weightSum = 0;

    for (final sample in samples) {
      final dx = x - sample.x;
      final dy = y - sample.y;
      final distSq = dx * dx + dy * dy;

      // If very close to a sample point, return its value directly
      if (distSq < epsilon) return sample.value;

      final dist = math.sqrt(distSq);
      if (dist > maxRadius) continue;

      final weight = 1.0 / math.pow(dist, power);
      weightedSum += weight * sample.value;
      weightSum += weight;
    }

    if (weightSum < epsilon) return null;
    return weightedSum / weightSum;
  }
}

/// Generates a complete heatmap grid from measurement samples.
class HeatmapGenerator {
  final SpatialInterpolator interpolator;

  const HeatmapGenerator({required this.interpolator});

  /// Generate a grid of interpolated values.
  /// [originX], [originY]: top-left corner of the grid in real coordinates.
  /// [width], [height]: size in real units (meters).
  /// [cellSize]: size of each grid cell in real units.
  List<List<double?>> generateGrid({
    required double originX,
    required double originY,
    required double width,
    required double height,
    required double cellSize,
    required List<SpatialSample> samples,
  }) {
    final cols = (width / cellSize).ceil();
    final rows = (height / cellSize).ceil();

    final grid = List.generate(rows, (row) {
      return List.generate(cols, (col) {
        final x = originX + col * cellSize + cellSize / 2;
        final y = originY + row * cellSize + cellSize / 2;
        return interpolator.interpolate(x, y, samples);
      });
    });

    return grid;
  }

  /// Compute bounding box of samples with padding.
  static ({double minX, double minY, double maxX, double maxY}) boundingBox(
    List<SpatialSample> samples, {
    double padding = 1.0,
  }) {
    if (samples.isEmpty) {
      return (minX: 0, minY: 0, maxX: 1, maxY: 1);
    }
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;

    for (final s in samples) {
      if (s.x < minX) minX = s.x;
      if (s.y < minY) minY = s.y;
      if (s.x > maxX) maxX = s.x;
      if (s.y > maxY) maxY = s.y;
    }

    return (
      minX: minX - padding,
      minY: minY - padding,
      maxX: maxX + padding,
      maxY: maxY + padding,
    );
  }
}
