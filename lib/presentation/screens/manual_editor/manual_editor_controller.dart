import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../core/geometry/measurement_helper.dart';
import '../../../core/geometry/snap_engine.dart';
import '../../../domain/entities/floor_plan.dart';
import '../../../domain/entities/vertex.dart' as domain;
import '../../../domain/entities/wall_segment.dart';
import '../../../domain/entities/manual_wall_type.dart';

const _uuid = Uuid();

/// Tool modes for the manual floor plan editor.
enum ManualEditorTool {
  select,
  drawWall,
  moveVertex,
  editMeasure,
  deleteSegment,
}

/// Represents an editable wall segment with extra metadata.
class EditableWall {
  final String id;
  final String startVertexId;
  final String endVertexId;
  double? lengthMeters; // user-defined length in meters
  ManualWallType wallType;
  double thickness; // visual thickness

  EditableWall({
    required this.id,
    required this.startVertexId,
    required this.endVertexId,
    this.lengthMeters,
    this.wallType = ManualWallType.common,
    this.thickness = 0.15,
  });

  EditableWall copy() => EditableWall(
        id: id,
        startVertexId: startVertexId,
        endVertexId: endVertexId,
        lengthMeters: lengthMeters,
        wallType: wallType,
        thickness: thickness,
      );
}

/// Snapshot for undo/redo.
class _Snapshot {
  final Map<String, domain.Vertex> vertices;
  final List<EditableWall> walls;

  _Snapshot({required this.vertices, required this.walls});
}

/// Controller for the manual floor plan editor.
/// Manages all editing state, snaps, undo/redo, and conversion.
class ManualEditorController extends ChangeNotifier {
  ManualEditorController({
    Map<String, domain.Vertex>? initialVertices,
    List<EditableWall>? initialWalls,
    double pixelsPerMeter = 50.0,
  })  : _vertices = initialVertices != null ? Map.from(initialVertices) : {},
        _walls = initialWalls != null
            ? initialWalls.map((w) => w.copy()).toList()
            : [],
        _pixelsPerMeter = pixelsPerMeter {
    _saveSnapshot();
  }

  // ── Data ─────────────────────────────────────────────

  Map<String, domain.Vertex> _vertices;
  List<EditableWall> _walls;
  double _pixelsPerMeter;

  Map<String, domain.Vertex> get vertices => _vertices;
  List<EditableWall> get walls => _walls;
  double get pixelsPerMeter => _pixelsPerMeter;

  // ── Tool state ───────────────────────────────────────

  ManualEditorTool _activeTool = ManualEditorTool.select;
  ManualEditorTool get activeTool => _activeTool;

  String? _selectedVertexId;
  String? _selectedWallId;
  String? _drawingStartVertexId;
  String? _chainFirstVertexId; // first vertex of current chain for closing

  String? get selectedVertexId => _selectedVertexId;
  String? get selectedWallId => _selectedWallId;
  String? get drawingStartVertexId => _drawingStartVertexId;

  // Temporary preview while drawing
  Offset? _previewEndpoint;
  Offset? get previewEndpoint => _previewEndpoint;

  // ── Snap engine ──────────────────────────────────────

  SnapEngine _snapEngine = const SnapEngine();
  SnapEngine get snapEngine => _snapEngine;
  SnapResult? _lastSnapResult;
  SnapResult? get lastSnapResult => _lastSnapResult;
  List<AlignmentGuide> _alignmentGuides = [];
  List<AlignmentGuide> get alignmentGuides => _alignmentGuides;

  // ── Display options ──────────────────────────────────

  bool _showGrid = true;
  bool get showGrid => _showGrid;

  bool _showMeasurements = true;
  bool get showMeasurements => _showMeasurements;

  // ── Undo / Redo ──────────────────────────────────────

  final List<_Snapshot> _undoStack = [];
  final List<_Snapshot> _redoStack = [];
  static const _maxHistory = 50;

  bool get canUndo => _undoStack.length > 1;
  bool get canRedo => _redoStack.isNotEmpty;

  // ── Stats ────────────────────────────────────────────

  double get totalPerimeter {
    double total = 0;
    for (final w in _walls) {
      final s = _vertices[w.startVertexId];
      final e = _vertices[w.endVertexId];
      if (s == null || e == null) continue;
      if (w.lengthMeters != null) {
        total += w.lengthMeters!;
      } else {
        total += MeasurementHelper.pixelsToMeters(
          MeasurementHelper.distanceBetween(
            Offset(s.x, s.y),
            Offset(e.x, e.y),
          ),
          _pixelsPerMeter,
        );
      }
    }
    return total;
  }

  // ══════════════════════════════════════════════════════
  //  PUBLIC METHODS
  // ══════════════════════════════════════════════════════

  void setTool(ManualEditorTool tool) {
    _activeTool = tool;
    _drawingStartVertexId = null;
    _chainFirstVertexId = null;
    _previewEndpoint = null;
    _selectedVertexId = null;
    _selectedWallId = null;
    _alignmentGuides = [];
    notifyListeners();
  }

  void toggleGrid() {
    _showGrid = !_showGrid;
    notifyListeners();
  }

  void toggleMeasurements() {
    _showMeasurements = !_showMeasurements;
    notifyListeners();
  }

  void updateSnapEngine({
    bool? snapAngle,
    bool? snapVertex,
    bool? snapGrid,
  }) {
    _snapEngine = _snapEngine.copyWith(
      snapToAngleEnabled: snapAngle,
      snapToVertexEnabled: snapVertex,
      snapToGridEnabled: snapGrid,
    );
    notifyListeners();
  }

  void setPixelsPerMeter(double ppm) {
    _pixelsPerMeter = ppm;
    notifyListeners();
  }

  // ── Selection ────────────────────────────────────────

  void selectVertex(String? id) {
    _selectedVertexId = id;
    _selectedWallId = null;
    notifyListeners();
  }

  void selectWall(String? id) {
    _selectedWallId = id;
    _selectedVertexId = null;
    notifyListeners();
  }

  // ── Hit testing ──────────────────────────────────────

  String? findVertexAt(Offset pos, {double radius = 15}) {
    for (final entry in _vertices.entries) {
      final dx = entry.value.x - pos.dx;
      final dy = entry.value.y - pos.dy;
      if (math.sqrt(dx * dx + dy * dy) < radius) {
        return entry.key;
      }
    }
    return null;
  }

  String? findWallAt(Offset pos, {double threshold = 12}) {
    for (final wall in _walls) {
      final start = _vertices[wall.startVertexId];
      final end = _vertices[wall.endVertexId];
      if (start == null || end == null) continue;
      final dist = _distToSegment(
        pos.dx, pos.dy,
        start.x, start.y,
        end.x, end.y,
      );
      if (dist < threshold) return wall.id;
    }
    return null;
  }

  // ── Drawing walls ────────────────────────────────────

  void handleTapForDraw(Offset scenePos) {
    final snapped = _snapEngine.snap(
      position: scenePos,
      vertices: _vertices,
      anchorVertexId: _drawingStartVertexId,
    );

    final pos = snapped.position;
    final existingId = snapped.snappedToVertex ? snapped.snappedVertexId : findVertexAt(pos);

    if (_drawingStartVertexId == null) {
      // First point
      if (existingId != null) {
        _drawingStartVertexId = existingId;
        _chainFirstVertexId = existingId;
      } else {
        final id = _uuid.v4();
        _vertices[id] = domain.Vertex(id: id, x: pos.dx, y: pos.dy);
        _drawingStartVertexId = id;
        _chainFirstVertexId = id;
      }
      _previewEndpoint = null;
      notifyListeners();
    } else {
      // Second point → complete wall
      // Check for closing: if snapping to chainFirstVertex
      final isClosing = existingId == _chainFirstVertexId &&
          _chainFirstVertexId != _drawingStartVertexId;

      String endId;
      if (existingId != null) {
        endId = existingId;
      } else {
        endId = _uuid.v4();
        _vertices[endId] = domain.Vertex(id: endId, x: pos.dx, y: pos.dy);
      }

      // Calculate length in meters
      final startV = _vertices[_drawingStartVertexId!]!;
      final endV = _vertices[endId]!;
      final pixelDist = MeasurementHelper.distanceBetween(
        Offset(startV.x, startV.y),
        Offset(endV.x, endV.y),
      );
      final meters = MeasurementHelper.pixelsToMeters(pixelDist, _pixelsPerMeter);

      _walls.add(EditableWall(
        id: _uuid.v4(),
        startVertexId: _drawingStartVertexId!,
        endVertexId: endId,
        lengthMeters: meters > 0 ? meters : null,
      ));

      if (isClosing) {
        // Closed contour → reset drawing
        _drawingStartVertexId = null;
        _chainFirstVertexId = null;
        _previewEndpoint = null;
      } else {
        // Chain: end becomes new start
        _drawingStartVertexId = endId;
      }

      _saveSnapshot();
      notifyListeners();
    }
  }

  void updatePreview(Offset scenePos) {
    if (_drawingStartVertexId == null) return;
    final snapped = _snapEngine.snap(
      position: scenePos,
      vertices: _vertices,
      anchorVertexId: _drawingStartVertexId,
    );
    _previewEndpoint = snapped.position;
    _lastSnapResult = snapped;
    _alignmentGuides = _snapEngine.getAlignmentGuides(
      snapped.position,
      _vertices,
      _drawingStartVertexId,
    );
    notifyListeners();
  }

  void cancelDrawing() {
    _drawingStartVertexId = null;
    _chainFirstVertexId = null;
    _previewEndpoint = null;
    _alignmentGuides = [];
    notifyListeners();
  }

  /// Close the current contour by connecting the last vertex to the first.
  void closeContour() {
    if (_drawingStartVertexId == null || _chainFirstVertexId == null) return;
    if (_drawingStartVertexId == _chainFirstVertexId) return;

    final startV = _vertices[_drawingStartVertexId!]!;
    final endV = _vertices[_chainFirstVertexId!]!;
    final pixelDist = MeasurementHelper.distanceBetween(
      Offset(startV.x, startV.y),
      Offset(endV.x, endV.y),
    );
    final meters = MeasurementHelper.pixelsToMeters(pixelDist, _pixelsPerMeter);

    _walls.add(EditableWall(
      id: _uuid.v4(),
      startVertexId: _drawingStartVertexId!,
      endVertexId: _chainFirstVertexId!,
      lengthMeters: meters > 0 ? meters : null,
    ));

    _drawingStartVertexId = null;
    _chainFirstVertexId = null;
    _previewEndpoint = null;
    _saveSnapshot();
    notifyListeners();
  }

  // ── Tap handler ──────────────────────────────────────

  void handleTap(Offset scenePos) {
    switch (_activeTool) {
      case ManualEditorTool.select:
      case ManualEditorTool.editMeasure:
        final vId = findVertexAt(scenePos);
        if (vId != null) {
          selectVertex(vId);
        } else {
          final wId = findWallAt(scenePos);
          if (wId != null) {
            selectWall(wId);
          } else {
            _selectedVertexId = null;
            _selectedWallId = null;
            notifyListeners();
          }
        }
        break;

      case ManualEditorTool.drawWall:
        handleTapForDraw(scenePos);
        break;

      case ManualEditorTool.moveVertex:
        final vId = findVertexAt(scenePos);
        selectVertex(vId);
        break;

      case ManualEditorTool.deleteSegment:
        final vId = findVertexAt(scenePos);
        if (vId != null) {
          deleteVertex(vId);
        } else {
          final wId = findWallAt(scenePos);
          if (wId != null) deleteWall(wId);
        }
        break;
    }
  }

  // ── Moving vertices ──────────────────────────────────

  void moveVertex(String vertexId, Offset newPos) {
    final v = _vertices[vertexId];
    if (v == null) return;

    final snapped = _snapEngine.snap(
      position: newPos,
      vertices: _vertices,
      excludeVertexId: vertexId,
    );

    _vertices[vertexId] = v.copyWith(x: snapped.position.dx, y: snapped.position.dy);
    _alignmentGuides = _snapEngine.getAlignmentGuides(
      snapped.position,
      _vertices,
      vertexId,
    );

    // Recalculate lengths for connected walls
    for (final wall in _walls) {
      if (wall.startVertexId == vertexId || wall.endVertexId == vertexId) {
        final s = _vertices[wall.startVertexId];
        final e = _vertices[wall.endVertexId];
        if (s != null && e != null) {
          wall.lengthMeters = MeasurementHelper.pixelsToMeters(
            MeasurementHelper.distanceBetween(
              Offset(s.x, s.y),
              Offset(e.x, e.y),
            ),
            _pixelsPerMeter,
          );
        }
      }
    }
    notifyListeners();
  }

  void finishMoveVertex() {
    _alignmentGuides = [];
    _saveSnapshot();
    notifyListeners();
  }

  // ── Editing measurements ─────────────────────────────

  void setWallLength(String wallId, double meters) {
    final wall = _walls.firstWhere((w) => w.id == wallId);
    final startV = _vertices[wall.startVertexId];
    final endV = _vertices[wall.endVertexId];
    if (startV == null || endV == null) return;
    if (meters <= 0) return;

    wall.lengthMeters = meters;

    // Adjust the end vertex position to match the new length
    final start = Offset(startV.x, startV.y);
    final end = Offset(endV.x, endV.y);
    final newEnd = MeasurementHelper.adjustToLength(
      start, end, meters, _pixelsPerMeter,
    );

    _vertices[wall.endVertexId] = endV.copyWith(x: newEnd.dx, y: newEnd.dy);

    // Recalculate lengths of walls connected to the moved vertex
    for (final w in _walls) {
      if (w.id == wallId) continue;
      if (w.startVertexId == wall.endVertexId || w.endVertexId == wall.endVertexId) {
        final s = _vertices[w.startVertexId];
        final e = _vertices[w.endVertexId];
        if (s != null && e != null) {
          w.lengthMeters = MeasurementHelper.pixelsToMeters(
            MeasurementHelper.distanceBetween(Offset(s.x, s.y), Offset(e.x, e.y)),
            _pixelsPerMeter,
          );
        }
      }
    }

    _saveSnapshot();
    notifyListeners();
  }

  void setWallType(String wallId, ManualWallType type) {
    final idx = _walls.indexWhere((w) => w.id == wallId);
    if (idx < 0) return;
    _walls[idx].wallType = type;
    _saveSnapshot();
    notifyListeners();
  }

  void setWallThickness(String wallId, double thickness) {
    final idx = _walls.indexWhere((w) => w.id == wallId);
    if (idx < 0) return;
    _walls[idx].thickness = thickness;
    _saveSnapshot();
    notifyListeners();
  }

  // ── Deleting ─────────────────────────────────────────

  void deleteVertex(String id) {
    _walls.removeWhere((w) => w.startVertexId == id || w.endVertexId == id);
    _vertices.remove(id);
    if (_selectedVertexId == id) _selectedVertexId = null;
    _saveSnapshot();
    notifyListeners();
  }

  void deleteWall(String id) {
    _walls.removeWhere((w) => w.id == id);
    if (_selectedWallId == id) _selectedWallId = null;
    // Clean up orphan vertices
    _cleanOrphanVertices();
    _saveSnapshot();
    notifyListeners();
  }

  void _cleanOrphanVertices() {
    final usedIds = <String>{};
    for (final w in _walls) {
      usedIds.add(w.startVertexId);
      usedIds.add(w.endVertexId);
    }
    _vertices.removeWhere((id, _) => !usedIds.contains(id));
  }

  // ── Insert vertex on wall ────────────────────────────

  void insertVertexOnWall(String wallId) {
    final wallIdx = _walls.indexWhere((w) => w.id == wallId);
    if (wallIdx < 0) return;
    final wall = _walls[wallIdx];
    final startV = _vertices[wall.startVertexId];
    final endV = _vertices[wall.endVertexId];
    if (startV == null || endV == null) return;

    // Midpoint
    final midId = _uuid.v4();
    _vertices[midId] = domain.Vertex(
      id: midId,
      x: (startV.x + endV.x) / 2,
      y: (startV.y + endV.y) / 2,
    );

    final halfLength = (wall.lengthMeters ?? 0) / 2;

    // Replace original wall with two halves
    _walls[wallIdx] = EditableWall(
      id: _uuid.v4(),
      startVertexId: wall.startVertexId,
      endVertexId: midId,
      lengthMeters: halfLength > 0 ? halfLength : null,
      wallType: wall.wallType,
      thickness: wall.thickness,
    );
    _walls.insert(
      wallIdx + 1,
      EditableWall(
        id: _uuid.v4(),
        startVertexId: midId,
        endVertexId: wall.endVertexId,
        lengthMeters: halfLength > 0 ? halfLength : null,
        wallType: wall.wallType,
        thickness: wall.thickness,
      ),
    );

    if (_selectedWallId == wallId) _selectedWallId = null;
    _saveSnapshot();
    notifyListeners();
  }

  // ── Undo / Redo ──────────────────────────────────────

  void undo() {
    if (_undoStack.length <= 1) return;
    _redoStack.add(_undoStack.removeLast());
    final snap = _undoStack.last;
    _vertices = Map.from(snap.vertices);
    _walls = snap.walls.map((w) => w.copy()).toList();
    _selectedVertexId = null;
    _selectedWallId = null;
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    final snap = _redoStack.removeLast();
    _undoStack.add(snap);
    _vertices = Map.from(snap.vertices);
    _walls = snap.walls.map((w) => w.copy()).toList();
    _selectedVertexId = null;
    _selectedWallId = null;
    notifyListeners();
  }

  // ── Convert to FloorPlan entities ────────────────────

  /// Convert the editor state to the app's central FloorPlan model.
  FloorPlan toFloorPlan({
    required String id,
    required String name,
    CalibrationData? calibration,
    String? baseImagePath,
    int? imageWidth,
    int? imageHeight,
  }) {
    // Convert EditableWalls → WallSegments
    final wallSegments = _walls.map((w) {
      WallMaterial material;
      switch (w.wallType) {
        case ManualWallType.common:
          material = WallMaterial.concrete;
        case ManualWallType.partition:
          material = WallMaterial.drywall;
        case ManualWallType.futureExpansion:
          material = WallMaterial.unknown;
      }

      return WallSegment(
        id: w.id,
        startVertexId: w.startVertexId,
        endVertexId: w.endVertexId,
        thickness: w.thickness,
        material: material,
      );
    }).toList();

    return FloorPlan(
      id: id,
      name: name,
      source: FloorPlanSource.manual,
      unitScale: _pixelsPerMeter,
      vertices: Map.from(_vertices),
      walls: wallSegments,
      calibration: calibration ?? const CalibrationData(),
      baseImagePath: baseImagePath,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  /// Load state from an existing FloorPlan.
  void loadFromFloorPlan(FloorPlan plan) {
    _vertices = Map.from(plan.vertices);
    _walls = plan.walls.map((w) {
      ManualWallType type;
      switch (w.material) {
        case WallMaterial.drywall:
          type = ManualWallType.partition;
        case WallMaterial.unknown:
          type = ManualWallType.futureExpansion;
        default:
          type = ManualWallType.common;
      }

      // Compute length from vertices
      final s = _vertices[w.startVertexId];
      final e = _vertices[w.endVertexId];
      double? lengthM;
      if (s != null && e != null) {
        lengthM = MeasurementHelper.pixelsToMeters(
          MeasurementHelper.distanceBetween(Offset(s.x, s.y), Offset(e.x, e.y)),
          plan.unitScale > 0 ? plan.unitScale : 50.0,
        );
      }

      return EditableWall(
        id: w.id,
        startVertexId: w.startVertexId,
        endVertexId: w.endVertexId,
        lengthMeters: lengthM,
        wallType: type,
        thickness: w.thickness,
      );
    }).toList();
    _pixelsPerMeter = plan.unitScale > 0 ? plan.unitScale : 50.0;
    _undoStack.clear();
    _redoStack.clear();
    _saveSnapshot();
    notifyListeners();
  }

  // ── Helpers ──────────────────────────────────────────

  EditableWall? getSelectedWall() {
    if (_selectedWallId == null) return null;
    return _walls.cast<EditableWall?>().firstWhere(
          (w) => w?.id == _selectedWallId,
          orElse: () => null,
        );
  }

  domain.Vertex? getSelectedVertex() {
    if (_selectedVertexId == null) return null;
    return _vertices[_selectedVertexId!];
  }

  /// Get all walls connected to a vertex.
  List<EditableWall> wallsConnectedTo(String vertexId) {
    return _walls
        .where((w) => w.startVertexId == vertexId || w.endVertexId == vertexId)
        .toList();
  }

  double wallAngleDegrees(EditableWall wall) {
    final s = _vertices[wall.startVertexId];
    final e = _vertices[wall.endVertexId];
    if (s == null || e == null) return 0;
    return MeasurementHelper.angleBetween(Offset(s.x, s.y), Offset(e.x, e.y));
  }

  void _saveSnapshot() {
    _undoStack.add(_Snapshot(
      vertices: {for (final e in _vertices.entries) e.key: e.value.copyWith()},
      walls: _walls.map((w) => w.copy()).toList(),
    ));
    if (_undoStack.length > _maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  double _distToSegment(
    double px, double py,
    double ax, double ay,
    double bx, double by,
  ) {
    final abx = bx - ax, aby = by - ay;
    final apx = px - ax, apy = py - ay;
    final t = ((apx * abx + apy * aby) / (abx * abx + aby * aby)).clamp(0.0, 1.0);
    final cx = ax + abx * t, cy = ay + aby * t;
    return math.sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
  }
}
