import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/geometry/measurement_helper.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/manual_wall_type.dart';
import '../../providers/providers.dart';
import 'manual_editor_controller.dart';
import 'manual_editor_painter.dart';

class ManualFloorPlanEditorScreen extends ConsumerStatefulWidget {
  final String projectId;
  const ManualFloorPlanEditorScreen({super.key, required this.projectId});

  @override
  ConsumerState<ManualFloorPlanEditorScreen> createState() =>
      _ManualFloorPlanEditorScreenState();
}

class _ManualFloorPlanEditorScreenState
    extends ConsumerState<ManualFloorPlanEditorScreen> {
  late ManualEditorController _controller;
  final _transformationController = TransformationController();

  @override
  void initState() {
    super.initState();
    _controller = ManualEditorController();

    final project = ref.read(currentProjectProvider);
    if (project != null && project.floorPlan.vertices.isNotEmpty) {
      _controller.loadFromFloorPlan(project.floorPlan);
    }

    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  Offset _toScene(Offset local) {
    return _transformationController.toScene(local);
  }

  void _onTapDown(TapDownDetails details) {
    final scenePos = _toScene(details.localPosition);
    _controller.handleTap(scenePos);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final scenePos = _toScene(details.localPosition);

    if (_controller.activeTool == ManualEditorTool.moveVertex &&
        _controller.selectedVertexId != null) {
      _controller.moveVertex(_controller.selectedVertexId!, scenePos);
    } else if (_controller.activeTool == ManualEditorTool.drawWall &&
        _controller.drawingStartVertexId != null) {
      _controller.updatePreview(scenePos);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_controller.activeTool == ManualEditorTool.moveVertex &&
        _controller.selectedVertexId != null) {
      _controller.finishMoveVertex();
    }
  }

  void _saveFloorPlan() {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    final updatedFloorPlan = _controller.toFloorPlan(
      id: project.floorPlan.id,
      name: project.floorPlan.name,
      calibration: project.floorPlan.calibration,
      baseImagePath: project.floorPlan.baseImagePath,
      imageWidth: project.floorPlan.imageWidth,
      imageHeight: project.floorPlan.imageHeight,
    );

    final updatedProject = project.copyWith(
      floorPlan: updatedFloorPlan.copyWith(
        createdAt: project.floorPlan.createdAt,
        updatedAt: DateTime.now(),
      ),
      updatedAt: DateTime.now(),
    );

    ref.read(currentProjectProvider.notifier).state = updatedProject;
    ref.read(projectRepositoryProvider).saveProject(updatedProject);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Planta salva com sucesso'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _showMeasureDialog(String wallId) {
    final wall = _controller.walls.cast<EditableWall?>().firstWhere(
          (w) => w?.id == wallId,
          orElse: () => null,
        );
    if (wall == null) return;

    final tc = TextEditingController(
      text: wall.lengthMeters?.toStringAsFixed(2) ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Medida da parede'),
        content: TextField(
          controller: tc,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Comprimento (metros)',
            suffixText: 'm',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(tc.text.replaceAll(',', '.'));
              if (val != null && val > 0) {
                _controller.setWallLength(wallId, val);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
  }

  void _centerView() {
    if (_controller.vertices.isEmpty) return;
    final verts = _controller.vertices.values;
    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    for (final v in verts) {
      if (v.x < minX) minX = v.x;
      if (v.x > maxX) maxX = v.x;
      if (v.y < minY) minY = v.y;
      if (v.y > maxY) maxY = v.y;
    }
    final cx = (minX + maxX) / 2;
    final cy = (minY + maxY) / 2;
    _transformationController.value = Matrix4.identity()
      ..translate(-cx + 1000, -cy + 1000);
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);

    return Scaffold(
      appBar: _buildAppBar(project?.name ?? 'Editor Manual'),
      body: Column(
        children: [
          _buildToolbar(),
          Expanded(
            child: Row(
              children: [
                // Main canvas
                Expanded(child: _buildCanvas()),
                // Contextual panel (when something is selected)
                if (_controller.selectedWallId != null ||
                    _controller.selectedVertexId != null)
                  _buildContextPanel(),
              ],
            ),
          ),
          _buildStatusBar(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(String title) {
    return AppBar(
      title: Text(title),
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
          onPressed: _controller.canUndo ? () => _controller.undo() : null,
          tooltip: 'Desfazer',
        ),
        IconButton(
          icon: const Icon(Icons.redo),
          onPressed: _controller.canRedo ? () => _controller.redo() : null,
          tooltip: 'Refazer',
        ),
        IconButton(
          icon: const Icon(Icons.center_focus_strong),
          onPressed: _centerView,
          tooltip: 'Centralizar planta',
        ),
        IconButton(
          icon: const Icon(Icons.save),
          onPressed: _saveFloorPlan,
          tooltip: 'Salvar',
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            switch (value) {
              case 'editor':
                _saveFloorPlan();
                context.push('/projects/${widget.projectId}/editor');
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
            PopupMenuItem(value: 'editor', child: Text('Editor Original')),
            PopupMenuItem(value: 'survey', child: Text('Iniciar Survey Wi-Fi')),
            PopupMenuItem(value: 'heatmap', child: Text('Ver Heatmap')),
            PopupMenuItem(value: 'calibrate', child: Text('Recalibrar')),
            PopupMenuItem(value: 'network', child: Text('Detalhes da Rede')),
            PopupMenuItem(value: 'export', child: Text('Exportar')),
          ],
        ),
      ],
    );
  }

  Widget _buildToolbar() {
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ToolButton(
              icon: Icons.near_me,
              label: 'Selecionar',
              isActive: _controller.activeTool == ManualEditorTool.select,
              onTap: () => _controller.setTool(ManualEditorTool.select),
            ),
            _ToolButton(
              icon: Icons.edit,
              label: 'Parede',
              isActive: _controller.activeTool == ManualEditorTool.drawWall,
              onTap: () => _controller.setTool(ManualEditorTool.drawWall),
            ),
            _ToolButton(
              icon: Icons.open_with,
              label: 'Mover',
              isActive: _controller.activeTool == ManualEditorTool.moveVertex,
              onTap: () => _controller.setTool(ManualEditorTool.moveVertex),
            ),
            _ToolButton(
              icon: Icons.straighten,
              label: 'Medida',
              isActive: _controller.activeTool == ManualEditorTool.editMeasure,
              onTap: () => _controller.setTool(ManualEditorTool.editMeasure),
            ),
            _ToolButton(
              icon: Icons.delete_outline,
              label: 'Excluir',
              isActive: _controller.activeTool == ManualEditorTool.deleteSegment,
              onTap: () => _controller.setTool(ManualEditorTool.deleteSegment),
            ),
            const VerticalDivider(width: 16),
            IconButton(
              icon: Icon(
                _controller.showGrid ? Icons.grid_on : Icons.grid_off,
              ),
              onPressed: () => _controller.toggleGrid(),
              tooltip: 'Grade',
              iconSize: 20,
            ),
            IconButton(
              icon: Icon(
                Icons.straighten,
                color: _controller.showMeasurements
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: () => _controller.toggleMeasurements(),
              tooltip: 'Mostrar medidas',
              iconSize: 20,
            ),
            IconButton(
              icon: Icon(
                Icons.rotate_90_degrees_ccw,
                color: _controller.snapEngine.snapToAngleEnabled
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: () => _controller.updateSnapEngine(
                snapAngle: !_controller.snapEngine.snapToAngleEnabled,
              ),
              tooltip: 'Snap ângulo',
              iconSize: 20,
            ),
            IconButton(
              icon: Icon(
                Icons.adjust,
                color: _controller.snapEngine.snapToVertexEnabled
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: () => _controller.updateSnapEngine(
                snapVertex: !_controller.snapEngine.snapToVertexEnabled,
              ),
              tooltip: 'Snap vértices',
              iconSize: 20,
            ),
            IconButton(
              icon: Icon(
                Icons.grid_4x4,
                color: _controller.snapEngine.snapToGridEnabled
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              onPressed: () => _controller.updateSnapEngine(
                snapGrid: !_controller.snapEngine.snapToGridEnabled,
              ),
              tooltip: 'Snap grade',
              iconSize: 20,
            ),
            const VerticalDivider(width: 16),
            if (_controller.drawingStartVertexId != null) ...[
              TextButton.icon(
                onPressed: () => _controller.closeContour(),
                icon: const Icon(Icons.check_box_outline_blank, size: 18),
                label: const Text('Fechar contorno'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.green[700],
                ),
              ),
              TextButton.icon(
                onPressed: () => _controller.cancelDrawing(),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Cancelar'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red[700],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCanvas() {
    final isPanMode = _controller.activeTool != ManualEditorTool.moveVertex;

    return GestureDetector(
      onTapDown: _onTapDown,
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: InteractiveViewer(
        transformationController: _transformationController,
        minScale: 0.1,
        maxScale: 15.0,
        panEnabled: isPanMode,
        child: CustomPaint(
          size: const Size(2000, 2000),
          painter: ManualEditorPainter(
            vertices: _controller.vertices,
            walls: _controller.walls,
            selectedVertexId: _controller.selectedVertexId,
            selectedWallId: _controller.selectedWallId,
            drawingStartVertexId: _controller.drawingStartVertexId,
            previewEndpoint: _controller.previewEndpoint,
            showGrid: _controller.showGrid,
            showMeasurements: _controller.showMeasurements,
            alignmentGuides: _controller.alignmentGuides,
            pixelsPerMeter: _controller.pixelsPerMeter,
          ),
        ),
      ),
    );
  }

  Widget _buildContextPanel() {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          left: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: _controller.selectedWallId != null
            ? _buildWallPanel()
            : _buildVertexPanel(),
      ),
    );
  }

  Widget _buildWallPanel() {
    final wall = _controller.getSelectedWall();
    if (wall == null) return const SizedBox.shrink();

    final startV = _controller.vertices[wall.startVertexId];
    final endV = _controller.vertices[wall.endVertexId];
    final angle = _controller.wallAngleDegrees(wall);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.horizontal_rule, size: 18),
            const SizedBox(width: 6),
            Text(
              'Parede',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => _controller.selectWall(null),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const Divider(),
        // Measurement
        _infoRow(
          'Medida',
          wall.lengthMeters != null
              ? MeasurementHelper.formatMeters(wall.lengthMeters!)
              : '—',
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showMeasureDialog(wall.id),
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('Editar medida'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Type
        _infoRow('Tipo', wall.wallType.label),
        const SizedBox(height: 4),
        DropdownButtonFormField<ManualWallType>(
          value: wall.wallType,
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          ),
          items: ManualWallType.values
              .map((t) => DropdownMenuItem(
                    value: t,
                    child: Text(t.label, style: const TextStyle(fontSize: 13)),
                  ))
              .toList(),
          onChanged: (val) {
            if (val != null) _controller.setWallType(wall.id, val);
          },
        ),
        const SizedBox(height: 12),
        _infoRow('Ângulo', '${angle.toStringAsFixed(1)}°'),
        if (startV != null)
          _infoRow('Início', '(${startV.x.toStringAsFixed(0)}, ${startV.y.toStringAsFixed(0)})'),
        if (endV != null)
          _infoRow('Fim', '(${endV.x.toStringAsFixed(0)}, ${endV.y.toStringAsFixed(0)})'),
        const SizedBox(height: 12),
        // Actions
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _controller.insertVertexOnWall(wall.id),
            icon: const Icon(Icons.add_circle_outline, size: 16),
            label: const Text('Inserir vértice'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _controller.deleteWall(wall.id),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Excluir parede'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVertexPanel() {
    final v = _controller.getSelectedVertex();
    if (v == null) return const SizedBox.shrink();

    final connected = _controller.wallsConnectedTo(v.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.radio_button_unchecked, size: 18),
            const SizedBox(width: 6),
            Text(
              'Vértice',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => _controller.selectVertex(null),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const Divider(),
        _infoRow('X', v.x.toStringAsFixed(1)),
        _infoRow('Y', v.y.toStringAsFixed(1)),
        _infoRow('Conexões', '${connected.length} parede(s)'),
        const SizedBox(height: 12),
        if (connected.isNotEmpty) ...[
          Text(
            'Paredes conectadas:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          for (final w in connected)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '• ${w.lengthMeters != null ? MeasurementHelper.formatMeters(w.lengthMeters!) : "sem medida"} (${w.wallType.label})',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _controller.deleteVertex(v.id),
            icon: const Icon(Icons.delete_outline, size: 16),
            label: const Text('Excluir vértice'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Text(
            'Vértices: ${_controller.vertices.length} · '
            'Paredes: ${_controller.walls.length}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(width: 16),
          Text(
            'Perímetro: ${MeasurementHelper.formatMeters(_controller.totalPerimeter)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Spacer(),
          Text(
            _toolLabel(_controller.activeTool),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  String _toolLabel(ManualEditorTool tool) {
    switch (tool) {
      case ManualEditorTool.select:
        return 'Selecionar';
      case ManualEditorTool.drawWall:
        return 'Desenhar Parede';
      case ManualEditorTool.moveVertex:
        return 'Mover Vértice';
      case ManualEditorTool.editMeasure:
        return 'Editar Medida';
      case ManualEditorTool.deleteSegment:
        return 'Excluir';
    }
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
