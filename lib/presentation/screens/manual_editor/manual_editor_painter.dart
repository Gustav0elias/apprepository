import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../core/geometry/measurement_helper.dart';
import '../../../core/geometry/snap_engine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/manual_wall_type.dart';
import '../../../domain/entities/vertex.dart' as domain;
import 'manual_editor_controller.dart';

class ManualEditorPainter extends CustomPainter {
  final Map<String, domain.Vertex> vertices;
  final List<EditableWall> walls;
  final String? selectedVertexId;
  final String? selectedWallId;
  final String? drawingStartVertexId;
  final Offset? previewEndpoint;
  final bool showGrid;
  final bool showMeasurements;
  final List<AlignmentGuide> alignmentGuides;
  final double pixelsPerMeter;

  ManualEditorPainter({
    required this.vertices,
    required this.walls,
    this.selectedVertexId,
    this.selectedWallId,
    this.drawingStartVertexId,
    this.previewEndpoint,
    this.showGrid = true,
    this.showMeasurements = true,
    this.alignmentGuides = const [],
    this.pixelsPerMeter = 50.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.canvasBackground,
    );

    if (showGrid) _drawGrid(canvas, size);

    _drawAlignmentGuides(canvas);

    // Draw walls
    for (final wall in walls) {
      _drawWall(canvas, wall);
    }

    // Draw preview line while drawing
    if (drawingStartVertexId != null && previewEndpoint != null) {
      final startV = vertices[drawingStartVertexId!];
      if (startV != null) {
        _drawPreviewLine(canvas, Offset(startV.x, startV.y), previewEndpoint!);
      }
    }

    // Draw vertices
    for (final entry in vertices.entries) {
      _drawVertex(canvas, entry.key, entry.value);
    }

    // Draw measurements
    if (showMeasurements) {
      for (final wall in walls) {
        _drawMeasurementLabel(canvas, wall);
      }
      // Preview measurement
      if (drawingStartVertexId != null && previewEndpoint != null) {
        final startV = vertices[drawingStartVertexId!];
        if (startV != null) {
          _drawPreviewMeasurement(
            canvas,
            Offset(startV.x, startV.y),
            previewEndpoint!,
          );
        }
      }
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    const gridSize = 50.0;
    final lightPaint = Paint()
      ..color = AppColors.gridColor.withOpacity(0.4)
      ..strokeWidth = 0.5;
    final majorPaint = Paint()
      ..color = AppColors.gridColor.withOpacity(0.8)
      ..strokeWidth = 1.0;

    for (double x = 0; x < size.width; x += gridSize) {
      final isMajor = (x % (gridSize * 5)) < 0.5;
      canvas.drawLine(
        Offset(x, 0), Offset(x, size.height),
        isMajor ? majorPaint : lightPaint,
      );
    }
    for (double y = 0; y < size.height; y += gridSize) {
      final isMajor = (y % (gridSize * 5)) < 0.5;
      canvas.drawLine(
        Offset(0, y), Offset(size.width, y),
        isMajor ? majorPaint : lightPaint,
      );
    }
  }

  void _drawAlignmentGuides(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.cyan.withOpacity(0.6)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const dashLength = 6.0;
    const gapLength = 4.0;

    for (final guide in alignmentGuides) {
      _drawDashedLine(canvas, guide.start, guide.end, paint, dashLength, gapLength);
    }
  }

  void _drawDashedLine(
    Canvas canvas, Offset start, Offset end, Paint paint,
    double dashLength, double gapLength,
  ) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final totalLength = math.sqrt(dx * dx + dy * dy);
    if (totalLength == 0) return;
    final ux = dx / totalLength;
    final uy = dy / totalLength;

    double drawn = 0;
    bool dash = true;
    while (drawn < totalLength) {
      final segLen = dash ? dashLength : gapLength;
      final segEnd = math.min(drawn + segLen, totalLength);
      if (dash) {
        canvas.drawLine(
          Offset(start.dx + ux * drawn, start.dy + uy * drawn),
          Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
          paint,
        );
      }
      drawn = segEnd;
      dash = !dash;
    }
  }

  void _drawWall(Canvas canvas, EditableWall wall) {
    final start = vertices[wall.startVertexId];
    final end = vertices[wall.endVertexId];
    if (start == null || end == null) return;

    final isSelected = wall.id == selectedWallId;

    Color color;
    double strokeWidth;

    switch (wall.wallType) {
      case ManualWallType.common:
        color = isSelected ? AppColors.wallSelected : AppColors.wallColor;
        strokeWidth = isSelected ? 5.0 : 3.5;
      case ManualWallType.partition:
        color = isSelected ? AppColors.wallSelected : const Color(0xFF78909C);
        strokeWidth = isSelected ? 4.0 : 2.5;
      case ManualWallType.futureExpansion:
        color = isSelected ? AppColors.wallSelected : const Color(0xFFBDBDBD);
        strokeWidth = isSelected ? 3.5 : 2.0;
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (wall.wallType == ManualWallType.futureExpansion) {
      // Dashed line for future expansion
      _drawDashedLine(
        canvas,
        Offset(start.x, start.y),
        Offset(end.x, end.y),
        paint,
        10,
        6,
      );
    } else {
      canvas.drawLine(
        Offset(start.x, start.y),
        Offset(end.x, end.y),
        paint,
      );
    }

    // Selection highlight
    if (isSelected) {
      final highlight = Paint()
        ..color = AppColors.wallSelected.withOpacity(0.15)
        ..strokeWidth = strokeWidth + 10
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(start.x, start.y),
        Offset(end.x, end.y),
        highlight,
      );
    }
  }

  void _drawVertex(Canvas canvas, String id, domain.Vertex v) {
    final isSelected = id == selectedVertexId;
    final isDrawStart = id == drawingStartVertexId;

    Color color;
    double radius;

    if (isSelected) {
      color = AppColors.vertexSelected;
      radius = 8;
    } else if (isDrawStart) {
      color = Colors.green;
      radius = 7;
    } else {
      color = AppColors.vertexColor;
      radius = 5;
    }

    // Fill
    canvas.drawCircle(Offset(v.x, v.y), radius, Paint()..color = color);

    // Outer ring for selected/active
    if (isSelected || isDrawStart) {
      canvas.drawCircle(
        Offset(v.x, v.y),
        radius + 4,
        Paint()
          ..color = color.withOpacity(0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _drawPreviewLine(Canvas canvas, Offset start, Offset end) {
    final paint = Paint()
      ..color = Colors.blue.withOpacity(0.5)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    _drawDashedLine(canvas, start, end, paint, 8, 4);

    // Preview endpoint circle
    canvas.drawCircle(
      end,
      5,
      Paint()..color = Colors.blue.withOpacity(0.5),
    );
  }

  void _drawMeasurementLabel(Canvas canvas, EditableWall wall) {
    final start = vertices[wall.startVertexId];
    final end = vertices[wall.endVertexId];
    if (start == null || end == null) return;

    final meters = wall.lengthMeters;
    if (meters == null || meters <= 0) return;

    final midX = (start.x + end.x) / 2;
    final midY = (start.y + end.y) / 2;

    final text = MeasurementHelper.formatMeters(meters);
    _drawLabel(canvas, Offset(midX, midY), text, Offset(start.x, start.y), Offset(end.x, end.y));
  }

  void _drawPreviewMeasurement(Canvas canvas, Offset start, Offset end) {
    final pixels = (end - start).distance;
    final meters = MeasurementHelper.pixelsToMeters(pixels, pixelsPerMeter);
    if (meters <= 0.01) return;

    final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
    final text = MeasurementHelper.formatMeters(meters);

    _drawLabel(canvas, mid, text, start, end, isPreview: true);
  }

  void _drawLabel(
    Canvas canvas,
    Offset mid,
    String text,
    Offset lineStart,
    Offset lineEnd, {
    bool isPreview = false,
  }) {
    // Calculate offset perpendicular to the line to prevent overlap
    final dx = lineEnd.dx - lineStart.dx;
    final dy = lineEnd.dy - lineStart.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len == 0) return;

    // Normal vector (perpendicular)
    final nx = -dy / len;
    final ny = dx / len;
    const offset = 14.0;
    final labelPos = Offset(mid.dx + nx * offset, mid.dy + ny * offset);

    final textSpan = TextSpan(
      text: text,
      style: TextStyle(
        color: isPreview ? Colors.blue : const Color(0xFF37474F),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        backgroundColor: Colors.white.withOpacity(0.85),
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    // Background
    final bgRect = Rect.fromCenter(
      center: labelPos,
      width: textPainter.width + 8,
      height: textPainter.height + 4,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(3)),
      Paint()..color = Colors.white.withOpacity(0.9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(3)),
      Paint()
        ..color = (isPreview ? Colors.blue : const Color(0xFF90A4AE)).withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );

    textPainter.paint(
      canvas,
      Offset(
        labelPos.dx - textPainter.width / 2,
        labelPos.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant ManualEditorPainter oldDelegate) => true;
}
