import 'dart:math' as math;
import 'package:flutter/material.dart';

class MeasurementHelper {
  MeasurementHelper._();

  /// Convert pixel distance to meters using the given scale.
  /// [pixelsPerMeter] indicates how many pixels represent 1 meter.
  static double pixelsToMeters(double pixels, double pixelsPerMeter) {
    if (pixelsPerMeter <= 0) return pixels;
    return pixels / pixelsPerMeter;
  }

  /// Convert meters to pixels.
  static double metersToPixels(double meters, double pixelsPerMeter) {
    return meters * pixelsPerMeter;
  }

  /// Calculate the angle in degrees between two points.
  static double angleBetween(Offset start, Offset end) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    return math.atan2(dy, dx) * 180 / math.pi;
  }

  /// Calculate distance between two points.
  static double distanceBetween(Offset a, Offset b) {
    return (b - a).distance;
  }

  /// Given [start], [direction] (in degrees) and [lengthMeters],
  /// compute the end point in pixel coordinates.
  static Offset endPointFromMeasure(
    Offset start,
    double directionDeg,
    double lengthMeters,
    double pixelsPerMeter,
  ) {
    final rad = directionDeg * math.pi / 180;
    final pixels = metersToPixels(lengthMeters, pixelsPerMeter);
    return Offset(
      start.dx + math.cos(rad) * pixels,
      start.dy + math.sin(rad) * pixels,
    );
  }

  /// Adjust an endpoint so that the segment has exactly [targetMeters] length
  /// while keeping the direction from [start] to [current].
  static Offset adjustToLength(
    Offset start,
    Offset current,
    double targetMeters,
    double pixelsPerMeter,
  ) {
    final dx = current.dx - start.dx;
    final dy = current.dy - start.dy;
    final currentLen = math.sqrt(dx * dx + dy * dy);
    if (currentLen == 0) return current;

    final targetPixels = metersToPixels(targetMeters, pixelsPerMeter);
    final scale = targetPixels / currentLen;
    return Offset(
      start.dx + dx * scale,
      start.dy + dy * scale,
    );
  }

  /// Format meters into a readable label.
  static String formatMeters(double meters) {
    if (meters < 0.01) return '0.00 m';
    if (meters < 1.0) {
      return '${(meters * 100).toStringAsFixed(0)} cm';
    }
    return '${meters.toStringAsFixed(2)} m';
  }

  /// Validate a measurement value.
  static String? validateMeasurement(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Informe a medida';
    }
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null) {
      return 'Valor inválido';
    }
    if (parsed <= 0) {
      return 'A medida deve ser maior que zero';
    }
    if (parsed > 1000) {
      return 'Medida muito grande (máx 1000m)';
    }
    return null;
  }
}
