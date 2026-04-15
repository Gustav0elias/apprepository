
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/vertex.dart' as domain;
import '../../../domain/entities/wall_segment.dart';

import '../../providers/providers.dart';

enum EditorMode { select, drawWall, move, delete }

class FloorPlanEditorScreen extends ConsumerStatefulWidget {
  final String projectId;
  const FloorPlanEditorScreen({super.key, required this.projectId});

  @override
  ConsumerState<FloorPlanEditorScreen> createState() =>
      _FloorPlanEditorScreenState();
}

class _FloorPlanEditorScreenState extends ConsumerState<FloorPlanEditorScreen> {
  static const _uuid = Uuid();
  final _transformationController = TransformationController();

  EditorMode _mode = EditorMode.select;
  String? _selectedVertexId;
  String? _selectedWallId;
  String? _drawingStartVertexId;
  bool _showGrid = true;
  bool _snapToAngle = true;
  bool _snapToVertex = true;

  // Undo/redo
  final List<_EditorSnapshot> _undoStack = [];
  final List<_EditorSnapshot> _redoStack = [];

  // Current floor plan state
  late Map<String, domain.Vertex> _vertices;
  late List<WallSegment> _walls;

  @override
  void initState() {
    super.initState();
    final project = ref.read(currentProjectProvider);
    _vertices = Map.from(project?.floorPlan.vertices ?? {});
    _walls = List.from(project?.floorPlan.walls ?? []);
    _saveSnapshot();
  }

  void _saveSnapshot() {
    _undoStack.add(_EditorSnapshot(
      vertices: Map.from(_vertices),
      walls: List.from(_walls),
    ));
    if (_undoStack.length > AppConstants.maxUndoHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void _undo() {
    if (_undoStack.length <= 1) return;
    _redoStack.add(_undoStack.removeLast());
    final snap = _undoStack.last;
    setState(() {
      _vertices = Map.from(snap.vertices);
      _walls = List.from(snap.walls);
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    final snap = _redoStack.removeLast();
    _undoStack.add(snap);
    setState(() {
      _vertices = Map.from(snap.vertices);
      _walls = List.from(snap.walls);
    });
  }

  Offset _toScene(Offset local) {
    return _transformationController.toScene(local);
  }

  String? _findVertexAt(Offset position, {double radius = 15}) {
    for (final entry in _vertices.entries) {
      final dx = entry.value.x - position.dx;
      final dy = entry.value.y - position.dy;
      if (math.sqrt(dx * dx + dy * dy) < radius) {
        return entry.key;
      }
    }
    return null;
  }

  String? _findWallAt(Offset position, {double threshold = 10}) {
    for (final wall in _walls) {
      final start = _vertices[wall.startVertexId];
      final end = _vertices[wall.endVertexId];
      if (start == null || end == null) continue;

      final dist = _distanceToSegment(
        position.dx, position.dy,
        start.x, start.y,
        end.x, end.y,
      );
      if (dist < threshold) return wall.id;
    }
    return null;
  }

  double _distanceToSegment(
      double px, double py, double ax, double ay, double bx, double by) {
    final abx = bx - ax, aby = by - ay;
    final apx = px - ax, apy = py - ay;
    final t = ((apx * abx + apy * aby) / (abx * abx + aby * aby)).clamp(0.0, 1.0);
    final cx = ax + abx * t, cy = ay + aby * t;
    final dx = px - cx, dy = py - cy;
    return math.sqrt(dx * dx + dy * dy);
  }

  Offset _snapPosition(Offset position) {
    var result = position;

    if (_snapToVertex && _drawingStartVertexId != null) {
      // Snap to existing vertices
      for (final entry in _vertices.entries) {
        if (entry.key == _drawingStartVertexId) continue;
        final dx = entry.value.x - position.dx;
        final dy = entry.value.y - position.dy;
        if (math.sqrt(dx * dx + dy * dy) < AppConstants.snapDistancePixels) {
          return Offset(entry.value.x, entry.value.y);
        }
      }
    }

    if (_snapToAngle && _drawingStartVertexId != null) {
      final startVertex = _vertices[_drawingStartVertexId!];
      if (startVertex != null) {
        final dx = position.dx - startVertex.x;
        final dy = position.dy - startVertex.y;
        final angle = math.atan2(dy, dx);
        final snapRad = 90.0 * math.pi / 180;
        final snapped = (angle / snapRad).round() * snapRad;
        final len = math.sqrt(dx * dx + dy * dy);

        if ((angle - snapped).abs() < AppConstants.snapAngleDegrees * math.pi / 180) {
          result = Offset(
            startVertex.x + math.cos(snapped) * len,
            startVertex.y + math.sin(snapped) * len,
          );
        }
      }
    }

    return result;
  }

  void _onTapCanvas(TapDownDetails details) {
    final pos = _toScene(details.localPosition);

    switch (_mode) {
      case EditorMode.select:
        final vertexId = _findVertexAt(pos);
        final wallId = vertexId == null ? _findWallAt(pos) : null;
        setState(() {
          _selectedVertexId = vertexId;
          _selectedWallId = wallId;
        });
        break;

      case EditorMode.drawWall:
        _handleDrawWall(pos);
        break;

      case EditorMode.delete:
        final vertexId = _findVertexAt(pos);
        if (vertexId != null) {
          _deleteVertex(vertexId);
        } else {
          final wallId = _findWallAt(pos);
          if (wallId != null) _deleteWall(wallId);
        }
        break;

      case EditorMode.move:
        final vertexId = _findVertexAt(pos);
        setState(() => _selectedVertexId = vertexId);
        break;
    }
  }

  void _handleDrawWall(Offset pos) {
    final snapped = _snapPosition(pos);
    final existingVertexId = _findVertexAt(snapped);

    if (_drawingStartVertexId == null) {
      // First point of wall
      if (existingVertexId != null) {
        setState(() => _drawingStartVertexId = existingVertexId);
      } else {
        final id = _uuid.v4();
        setState(() {
          _vertices[id] = domain.Vertex(
            id: id,
            x: snapped.dx,
            y: snapped.dy,
          );
          _drawingStartVertexId = id;
        });
      }
    } else {
      // Second point - complete wall
      String endId;
      if (existingVertexId != null) {
        endId = existingVertexId;
      } else {
        endId = _uuid.v4();
        _vertices[endId] = domain.Vertex(
          id: endId,
          x: snapped.dx,
          y: snapped.dy,
        );
      }

      final wallId = _uuid.v4();
      setState(() {
        _walls.add(WallSegment(
          id: wallId,
          startVertexId: _drawingStartVertexId!,
          endVertexId: endId,
        ));
        _drawingStartVertexId = endId; // Chain walls
      });
      _saveSnapshot();
    }
  }

  void _deleteVertex(String id) {
    setState(() {
      _walls.removeWhere((w) => w.startVertexId == id || w.endVertexId == id);
      _vertices.remove(id);
      if (_selectedVertexId == id) _selectedVertexId = null;
    });
    _saveSnapshot();
  }

  void _deleteWall(String id) {
    setState(() {
      _walls.removeWhere((w) => w.id == id);
      if (_selectedWallId == id) _selectedWallId = null;
    });
    _saveSnapshot();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_mode == EditorMode.move && _selectedVertexId != null) {
      final pos = _toScene(details.localPosition);
      setState(() {
        _vertices[_selectedVertexId!] = _vertices[_selectedVertexId!]!.copyWith(
          x: pos.dx,
          y: pos.dy,
        );
      });
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_mode == EditorMode.move && _selectedVertexId != null) {
      _saveSnapshot();
    }
  }

  void _saveFloorPlan() {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    final updatedProject = project.copyWith(
      floorPlan: project.floorPlan.copyWith(
        vertices: Map.from(_vertices),
        walls: List.from(_walls),
        updatedAt: DateTime.now(),
      ),
      updatedAt: DateTime.now(),
    );

    ref.read(currentProjectProvider.notifier).state = updatedProject;
    ref.read(projectRepositoryProvider).saveProject(updatedProject);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Planta salva'), duration: Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);
    final imagePath = project?.floorPlan.baseImagePath;

    return Scaffold(
      appBar: AppBar(
        title: Text(project?.name ?? 'Editor de Planta'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            _saveFloorPlan();
            context.go('/projects');
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            onPressed: _undoStack.length > 1 ? _undo : null,
            tooltip: 'Desfazer',
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            onPressed: _redoStack.isNotEmpty ? _redo : null,
            tooltip: 'Refazer',
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveFloorPlan,
            tooltip: 'Salvar',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'survey':
                  _saveFloorPlan();
                  context.push('/projects/${widget.projectId}/survey');
                case 'heatmap':
                  _saveFloorPlan();
                  context.push('/projects/${widget.projectId}/heatmap');
                case 'calibrate':
                  context.push('/projects/${widget.projectId}/calibrate');
                case 'network':
                  context.push('/projects/${widget.projectId}/network-details');
                case 'export':
                  context.push('/projects/${widget.projectId}/export');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'survey', child: Text('Iniciar Survey Wi-Fi')),
              PopupMenuItem(value: 'heatmap', child: Text('Ver Heatmap')),
              PopupMenuItem(value: 'calibrate', child: Text('Recalibrar')),
              PopupMenuItem(value: 'network', child: Text('Detalhes da Rede')),
              PopupMenuItem(value: 'export', child: Text('Exportar')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Toolbar
          _EditorToolbar(
            mode: _mode,
            showGrid: _showGrid,
            snapToAngle: _snapToAngle,
            snapToVertex: _snapToVertex,
            onModeChanged: (m) => setState(() {
              _mode = m;
              _drawingStartVertexId = null;
              _selectedVertexId = null;
              _selectedWallId = null;
            }),
            onShowGridChanged: (v) => setState(() => _showGrid = v),
            onSnapAngleChanged: (v) => setState(() => _snapToAngle = v),
            onSnapVertexChanged: (v) => setState(() => _snapToVertex = v),
          ),

          // Canvas
          Expanded(
            child: GestureDetector(
              onTapDown: _onTapCanvas,
              onPanUpdate: _mode == EditorMode.move ? _onPanUpdate : null,
              onPanEnd: _mode == EditorMode.move ? _onPanEnd : null,
              child: InteractiveViewer(
                transformationController: _transformationController,
                minScale: 0.2,
                maxScale: 10.0,
                panEnabled: _mode != EditorMode.move,
                child: CustomPaint(
                  size: const Size(2000, 2000),
                  painter: _FloorPlanPainter(
                    vertices: _vertices,
                    walls: _walls,
                    selectedVertexId: _selectedVertexId,
                    selectedWallId: _selectedWallId,
                    showGrid: _showGrid,
                    imagePath: imagePath,
                    drawingStartVertexId: _drawingStartVertexId,
                  ),
                ),
              ),
            ),
          ),

          // Status bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                Text(
                  'Vértices: ${_vertices.length} · Paredes: ${_walls.length}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                Text(
                  'Modo: ${_modeLabel(_mode)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _modeLabel(EditorMode mode) {
    switch (mode) {
      case EditorMode.select:
        return 'Selecionar';
      case EditorMode.drawWall:
        return 'Desenhar Parede';
      case EditorMode.move:
        return 'Mover';
      case EditorMode.delete:
        return 'Excluir';
    }
  }
}

class _EditorSnapshot {
  final Map<String, domain.Vertex> vertices;
  final List<WallSegment> walls;
  _EditorSnapshot({required this.vertices, required this.walls});
}

class _EditorToolbar extends StatelessWidget {
  final EditorMode mode;
  final bool showGrid;
  final bool snapToAngle;
  final bool snapToVertex;
  final ValueChanged<EditorMode> onModeChanged;
  final ValueChanged<bool> onShowGridChanged;
  final ValueChanged<bool> onSnapAngleChanged;
  final ValueChanged<bool> onSnapVertexChanged;

  const _EditorToolbar({
    required this.mode,
    required this.showGrid,
    required this.snapToAngle,
    required this.snapToVertex,
    required this.onModeChanged,
    required this.onShowGridChanged,
    required this.onSnapAngleChanged,
    required this.onSnapVertexChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          _ToolButton(
            icon: Icons.near_me,
            label: 'Selecionar',
            isActive: mode == EditorMode.select,
            onTap: () => onModeChanged(EditorMode.select),
          ),
          _ToolButton(
            icon: Icons.edit,
            label: 'Parede',
            isActive: mode == EditorMode.drawWall,
            onTap: () => onModeChanged(EditorMode.drawWall),
          ),
          _ToolButton(
            icon: Icons.open_with,
            label: 'Mover',
            isActive: mode == EditorMode.move,
            onTap: () => onModeChanged(EditorMode.move),
          ),
          _ToolButton(
            icon: Icons.delete_outline,
            label: 'Excluir',
            isActive: mode == EditorMode.delete,
            onTap: () => onModeChanged(EditorMode.delete),
          ),
          const VerticalDivider(width: 16),
          IconButton(
            icon: Icon(showGrid ? Icons.grid_on : Icons.grid_off),
            onPressed: () => onShowGridChanged(!showGrid),
            tooltip: 'Grade',
            iconSize: 20,
          ),
          IconButton(
            icon: Icon(
              Icons.rotate_90_degrees_ccw,
              color: snapToAngle ? Theme.of(context).colorScheme.primary : null,
            ),
            onPressed: () => onSnapAngleChanged(!snapToAngle),
            tooltip: 'Snap 90°',
            iconSize: 20,
          ),
          IconButton(
            icon: Icon(
              Icons.adjust,
              color: snapToVertex ? Theme.of(context).colorScheme.primary : null,
            ),
            onPressed: () => onSnapVertexChanged(!snapToVertex),
            tooltip: 'Snap vértices',
            iconSize: 20,
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: isActive
            ? Theme.of(context).colorScheme.primaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20),
                Text(label, style: const TextStyle(fontSize: 10)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloorPlanPainter extends CustomPainter {
  final Map<String, domain.Vertex> vertices;
  final List<WallSegment> walls;
  final String? selectedVertexId;
  final String? selectedWallId;
  final bool showGrid;
  final String? imagePath;
  final String? drawingStartVertexId;

  _FloorPlanPainter({
    required this.vertices,
    required this.walls,
    this.selectedVertexId,
    this.selectedWallId,
    this.showGrid = true,
    this.imagePath,
    this.drawingStartVertexId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.canvasBackground,
    );

    // Grid
    if (showGrid) {
      _drawGrid(canvas, size);
    }

    // Walls
    for (final wall in walls) {
      final start = vertices[wall.startVertexId];
      final end = vertices[wall.endVertexId];
      if (start == null || end == null) continue;

      final isSelected = wall.id == selectedWallId;
      final paint = Paint()
        ..color = isSelected ? AppColors.wallSelected : AppColors.wallColor
        ..strokeWidth = isSelected ? 4.0 : 3.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(start.x, start.y),
        Offset(end.x, end.y),
        paint,
      );
    }

    // Vertices
    for (final entry in vertices.entries) {
      final v = entry.value;
      final isSelected = entry.key == selectedVertexId;
      final isDrawStart = entry.key == drawingStartVertexId;

      final paint = Paint()
        ..color = isSelected
            ? AppColors.vertexSelected
            : isDrawStart
                ? Colors.green
                : AppColors.vertexColor;

      canvas.drawCircle(
        Offset(v.x, v.y),
        isSelected ? 7 : 5,
        paint,
      );

      if (isSelected || isDrawStart) {
        canvas.drawCircle(
          Offset(v.x, v.y),
          isSelected ? 10 : 8,
          Paint()
            ..color = paint.color.withOpacity(0.3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  void _drawGrid(Canvas canvas, Size size) {
    const gridSize = 50.0;
    final paint = Paint()
      ..color = AppColors.gridColor
      ..strokeWidth = 0.5;

    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloorPlanPainter oldDelegate) => true;
}
