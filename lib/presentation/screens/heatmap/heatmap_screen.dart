import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/signal_utils.dart';

import '../../../domain/entities/vertex.dart' as domain;
import '../../../domain/entities/wall_segment.dart';
import '../../../domain/entities/measurement_point.dart';
import '../../../domain/entities/heatmap_layer.dart';

import '../../providers/providers.dart';

class HeatmapScreen extends ConsumerStatefulWidget {
  final String projectId;
  const HeatmapScreen({super.key, required this.projectId});

  @override
  ConsumerState<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends ConsumerState<HeatmapScreen> {
  final _transformationController = TransformationController();
  final _repaintKey = GlobalKey();

  HeatmapLayer? _heatmap;
  double _cellSize = AppConstants.defaultCellSize;
  double _idwPower = AppConstants.defaultIdwPower;
  double _idwRadius = AppConstants.defaultIdwRadius;
  double _opacity = 0.6;
  bool _showWalls = true;
  bool _showMeasurements = false;
  bool _showLegend = true;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _generateHeatmap());
  }

  void _generateHeatmap() {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    final allMeasurements = project.sessions
        .expand((s) => s.measurements)
        .toList();

    if (allMeasurements.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma medição encontrada. Realize um survey primeiro.')),
      );
      return;
    }

    setState(() => _isGenerating = true);

    final generateHeatmap = ref.read(generateHeatmapUseCaseProvider);

    // Calculate bounds from measurements
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final m in allMeasurements) {
      if (m.x < minX) minX = m.x;
      if (m.y < minY) minY = m.y;
      if (m.x > maxX) maxX = m.x;
      if (m.y > maxY) maxY = m.y;
    }

    const padding = 2.0;
    final width = (maxX - minX) + padding * 2;
    final height = (maxY - minY) + padding * 2;

    final heatmap = generateHeatmap.execute(
      sessionId: 'combined',
      measurements: allMeasurements,
      areaWidth: width.clamp(1, 500),
      areaHeight: height.clamp(1, 500),
      originX: minX - padding,
      originY: minY - padding,
      cellSize: _cellSize,
      idwPower: _idwPower,
      idwRadius: _idwRadius,
    );

    setState(() {
      _heatmap = heatmap;
      _isGenerating = false;
    });
  }

  Future<Uint8List?> _captureHeatmap() async {
    final boundary = _repaintKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Heatmap de Cobertura'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showSettingsDialog,
            tooltip: 'Configurações',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () async {
              final bytes = await _captureHeatmap();
              if (bytes != null && mounted) {
                final exportUc = ref.read(exportProjectUseCaseProvider);
                final path = await exportUc.exportAsImage(bytes, project.name);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Exportado: $path')),
                  );
                }
              }
            },
            tooltip: 'Exportar imagem',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isGenerating)
            const LinearProgressIndicator()
          else if (_heatmap == null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.map, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text('Nenhum dado para gerar heatmap'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () =>
                          context.push('/projects/${widget.projectId}/survey'),
                      child: const Text('Realizar Survey'),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: RepaintBoundary(
                key: _repaintKey,
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 0.2,
                  maxScale: 10.0,
                  child: CustomPaint(
                    size: const Size(2000, 2000),
                    painter: _HeatmapPainter(
                      heatmap: _heatmap!,
                      vertices: project.floorPlan.vertices,
                      walls: project.floorPlan.walls,
                      measurements: project.sessions
                          .expand((s) => s.measurements)
                          .toList(),
                      showWalls: _showWalls,
                      showMeasurements: _showMeasurements,
                      opacity: _opacity,
                    ),
                  ),
                ),
              ),
            ),

          // Legend
          if (_showLegend && _heatmap != null)
            Container(
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.surface,
              child: Column(
                children: [
                  Container(
                    height: 20,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: LinearGradient(
                        colors: AppColors.heatmapGradient,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Fraco (-100 dBm)',
                          style: Theme.of(context).textTheme.bodySmall),
                      Text('Forte (-30 dBm)',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showSettingsDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Configurações do Heatmap',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                Text('Potência IDW: ${_idwPower.toStringAsFixed(1)}'),
                Slider(
                  value: _idwPower,
                  min: 1,
                  max: 5,
                  divisions: 8,
                  onChanged: (v) => setSheetState(() => _idwPower = v),
                ),
                Text('Raio de influência: ${_idwRadius.toStringAsFixed(1)}m'),
                Slider(
                  value: _idwRadius,
                  min: 2,
                  max: 50,
                  divisions: 24,
                  onChanged: (v) => setSheetState(() => _idwRadius = v),
                ),
                Text('Opacidade: ${(_opacity * 100).round()}%'),
                Slider(
                  value: _opacity,
                  min: 0.1,
                  max: 1.0,
                  divisions: 9,
                  onChanged: (v) {
                    setSheetState(() => _opacity = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text('Mostrar paredes'),
                  value: _showWalls,
                  onChanged: (v) {
                    setSheetState(() => _showWalls = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text('Mostrar pontos de medição'),
                  value: _showMeasurements,
                  onChanged: (v) {
                    setSheetState(() => _showMeasurements = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text('Mostrar legenda'),
                  value: _showLegend,
                  onChanged: (v) {
                    setSheetState(() => _showLegend = v);
                    setState(() {});
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _generateHeatmap();
                    },
                    child: const Text('Regenerar Heatmap'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  final HeatmapLayer heatmap;
  final Map<String, domain.Vertex> vertices;
  final List<WallSegment> walls;
  final List<MeasurementPoint> measurements;
  final bool showWalls;
  final bool showMeasurements;
  final double opacity;

  _HeatmapPainter({
    required this.heatmap,
    required this.vertices,
    required this.walls,
    required this.measurements,
    required this.showWalls,
    required this.showMeasurements,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.canvasBackground,
    );

    // Draw heatmap cells
    for (int row = 0; row < heatmap.gridResolutionY; row++) {
      for (int col = 0; col < heatmap.gridResolutionX; col++) {
        final value = heatmap.valueAt(col, row);
        if (value == null) continue;

        final color = _rssiToColor(value.round());
        final cellX = heatmap.originX + col * heatmap.cellSizeMeters;
        final cellY = heatmap.originY + row * heatmap.cellSizeMeters;

        canvas.drawRect(
          Rect.fromLTWH(cellX, cellY, heatmap.cellSizeMeters, heatmap.cellSizeMeters),
          Paint()..color = color.withOpacity(opacity),
        );
      }
    }

    // Walls
    if (showWalls) {
      final wallPaint = Paint()
        ..color = AppColors.wallColor
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;

      for (final wall in walls) {
        final start = vertices[wall.startVertexId];
        final end = vertices[wall.endVertexId];
        if (start == null || end == null) continue;
        canvas.drawLine(
            Offset(start.x, start.y), Offset(end.x, end.y), wallPaint);
      }
    }

    // Measurement points
    if (showMeasurements) {
      for (final m in measurements) {
        canvas.drawCircle(
          Offset(m.x, m.y),
          3,
          Paint()..color = Colors.black54,
        );
      }
    }
  }

  Color _rssiToColor(int rssi) {
    final t = rssiToNormalized(rssi);
    final colors = AppColors.heatmapGradient;

    if (t <= 0) return colors.first;
    if (t >= 1) return colors.last;

    final segment = t * (colors.length - 1);
    final index = segment.floor();
    final frac = segment - index;

    return Color.lerp(colors[index], colors[index + 1], frac)!;
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) => true;
}
