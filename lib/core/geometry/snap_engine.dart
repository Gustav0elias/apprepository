import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/entities/vertex.dart';

class SnapResult {
  final Offset position;
  final bool snappedToVertex;
  final bool snappedToAngle;
  final bool snappedToGrid;
  final String? snappedVertexId;
  final double? snappedAngle;

  const SnapResult({
    required this.position,
    this.snappedToVertex = false,
    this.snappedToAngle = false,
    this.snappedToGrid = false,
    this.snappedVertexId,
    this.snappedAngle,
  });
}

class AlignmentGuide {
  final Offset start;
  final Offset end;
  final bool isHorizontal;

  const AlignmentGuide({
    required this.start,
    required this.end,
    required this.isHorizontal,
  });
}

class SnapEngine {
  static const List<double> snapAngles = [0, 45, 90, 135, 180, 225, 270, 315];
  static const double angleToleranceDeg = 7.0;
  static const double vertexSnapRadius = 20.0;
  static const double gridSnapRadius = 10.0;
  static const double closingSnapRadius = 25.0;

  final double gridSize;
  final bool snapToAngleEnabled;
  final bool snapToVertexEnabled;
  final bool snapToGridEnabled;

  const SnapEngine({
    this.gridSize = 50.0,
    this.snapToAngleEnabled = true,
    this.snapToVertexEnabled = true,
    this.snapToGridEnabled = false,
  });

  SnapEngine copyWith({
    double? gridSize,
    bool? snapToAngleEnabled,
    bool? snapToVertexEnabled,
    bool? snapToGridEnabled,
  }) =>
      SnapEngine(
        gridSize: gridSize ?? this.gridSize,
        snapToAngleEnabled: snapToAngleEnabled ?? this.snapToAngleEnabled,
        snapToVertexEnabled: snapToVertexEnabled ?? this.snapToVertexEnabled,
        snapToGridEnabled: snapToGridEnabled ?? this.snapToGridEnabled,
      );

  SnapResult snap({
    required Offset position,
    required Map<String, Vertex> vertices,
    String? anchorVertexId,
    String? excludeVertexId,
  }) {
    var result = position;
    bool snappedVertex = false;
    bool snappedAngle = false;
    bool snappedGrid = false;
    String? snappedVId;
    double? snappedAng;

    // 1. Snap to existing vertex (highest priority)
    if (snapToVertexEnabled) {
      for (final entry in vertices.entries) {
        if (entry.key == excludeVertexId) continue;
        final v = entry.value;
        final dist = (Offset(v.x, v.y) - position).distance;
        if (dist < vertexSnapRadius) {
          return SnapResult(
            position: Offset(v.x, v.y),
            snappedToVertex: true,
            snappedVertexId: entry.key,
          );
        }
      }
    }

    // 2. Snap to angle from anchor
    if (snapToAngleEnabled && anchorVertexId != null) {
      final anchor = vertices[anchorVertexId];
      if (anchor != null) {
        final dx = position.dx - anchor.x;
        final dy = position.dy - anchor.y;
        final currentAngle = math.atan2(dy, dx) * 180 / math.pi;
        final length = math.sqrt(dx * dx + dy * dy);

        for (final snapAngle in snapAngles) {
          var adjustedAngle = snapAngle;
          if (adjustedAngle > 180) adjustedAngle -= 360;

          var diff = (currentAngle - adjustedAngle).abs();
          if (diff > 180) diff = 360 - diff;

          if (diff < angleToleranceDeg) {
            final rad = adjustedAngle * math.pi / 180;
            result = Offset(
              anchor.x + math.cos(rad) * length,
              anchor.y + math.sin(rad) * length,
            );
            snappedAngle = true;
            snappedAng = adjustedAngle;
            break;
          }
        }
      }
    }

    // 3. Snap to grid
    if (snapToGridEnabled && !snappedAngle) {
      final gx = (result.dx / gridSize).round() * gridSize;
      final gy = (result.dy / gridSize).round() * gridSize;
      if ((result.dx - gx).abs() < gridSnapRadius) {
        result = Offset(gx, result.dy);
        snappedGrid = true;
      }
      if ((result.dy - gy).abs() < gridSnapRadius) {
        result = Offset(result.dx, gy);
        snappedGrid = true;
      }
    }

    return SnapResult(
      position: result,
      snappedToVertex: snappedVertex,
      snappedToAngle: snappedAngle,
      snappedToGrid: snappedGrid,
      snappedVertexId: snappedVId,
      snappedAngle: snappedAng,
    );
  }

  /// Check if position is close enough to the first vertex to close the contour.
  bool isCloseToFirstVertex(
    Offset position,
    String? firstVertexId,
    Map<String, Vertex> vertices,
  ) {
    if (firstVertexId == null) return false;
    final first = vertices[firstVertexId];
    if (first == null) return false;
    return (Offset(first.x, first.y) - position).distance < closingSnapRadius;
  }

  List<AlignmentGuide> getAlignmentGuides(
    Offset position,
    Map<String, Vertex> vertices,
    String? excludeId,
  ) {
    final guides = <AlignmentGuide>[];
    const tolerance = 5.0;

    for (final entry in vertices.entries) {
      if (entry.key == excludeId) continue;
      final v = entry.value;

      if ((position.dx - v.x).abs() < tolerance) {
        guides.add(AlignmentGuide(
          start: Offset(v.x, math.min(position.dy, v.y) - 50),
          end: Offset(v.x, math.max(position.dy, v.y) + 50),
          isHorizontal: false,
        ));
      }
      if ((position.dy - v.y).abs() < tolerance) {
        guides.add(AlignmentGuide(
          start: Offset(math.min(position.dx, v.x) - 50, v.y),
          end: Offset(math.max(position.dx, v.x) + 50, v.y),
          isHorizontal: true,
        ));
      }
    }
    return guides;
  }
}
