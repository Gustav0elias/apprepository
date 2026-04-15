import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/math/calibration.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/calibration_point.dart';
import '../../../domain/entities/floor_plan.dart';
import '../../providers/providers.dart';

class CalibrationScreen extends ConsumerStatefulWidget {
  final String projectId;
  const CalibrationScreen({super.key, required this.projectId});

  @override
  ConsumerState<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends ConsumerState<CalibrationScreen> {
  static const _uuid = Uuid();
  final _transformationController = TransformationController();
  List<CalibrationPoint> _points = [];
  int? _selectedPointIndex;
  bool _isEditingRealCoords = false;
  String? _calibrationError;
  CalibrationResult? _result;

  final _realXController = TextEditingController();
  final _realYController = TextEditingController();

  @override
  void dispose() {
    _transformationController.dispose();
    _realXController.dispose();
    _realYController.dispose();
    super.dispose();
  }

  void _onTapImage(TapDownDetails details) {
    final transformed = _transformationController.toScene(details.localPosition);

    setState(() {
      _points.add(CalibrationPoint(
        id: _uuid.v4(),
        imageX: transformed.dx,
        imageY: transformed.dy,
        label: 'P${_points.length + 1}',
      ));
      _selectedPointIndex = _points.length - 1;
      _isEditingRealCoords = true;
      _realXController.clear();
      _realYController.clear();
    });
  }

  void _saveRealCoords() {
    if (_selectedPointIndex == null) return;
    final x = double.tryParse(_realXController.text);
    final y = double.tryParse(_realYController.text);
    if (x == null || y == null) return;

    setState(() {
      _points[_selectedPointIndex!] = _points[_selectedPointIndex!].copyWith(
        realX: x,
        realY: y,
      );
      _isEditingRealCoords = false;
    });
  }

  void _deleteSelectedPoint() {
    if (_selectedPointIndex == null) return;
    setState(() {
      _points.removeAt(_selectedPointIndex!);
      _selectedPointIndex = null;
      _isEditingRealCoords = false;
    });
  }

  void _performCalibration() {
    final withCoords = _points.where((p) => p.hasRealCoordinates).length;
    if (withCoords < AppConstants.minCalibrationPoints) {
      setState(() {
        _calibrationError =
            'São necessários pelo menos ${AppConstants.minCalibrationPoints} pontos com coordenadas. Você tem $withCoords.';
      });
      return;
    }

    try {
      final result = CalibrationEngine.computeBest(_points);
      setState(() {
        _result = result;
        _calibrationError = null;
      });
    } catch (e) {
      setState(() => _calibrationError = e.toString());
    }
  }

  void _applyCalibration() {
    if (_result == null) return;
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    final updatedCalibration = CalibrationData(
      points: _points,
      transformMatrix: _result!.transformMatrix,
      residualError: _result!.residualError,
      isHomographic: _result!.isHomographic,
    );

    final updatedProject = project.copyWith(
      floorPlan: project.floorPlan.copyWith(
        calibration: updatedCalibration,
        updatedAt: DateTime.now(),
      ),
      updatedAt: DateTime.now(),
    );

    ref.read(currentProjectProvider.notifier).state = updatedProject;
    ref.read(projectRepositoryProvider).saveProject(updatedProject);

    context.go('/projects/${widget.projectId}/editor');
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);
    final imagePath = project?.floorPlan.baseImagePath;
    final pointsWithCoords = _points.where((p) => p.hasRealCoordinates).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calibração Espacial'),
        actions: [
          if (_result != null)
            TextButton.icon(
              onPressed: _applyCalibration,
              icon: const Icon(Icons.check),
              label: const Text('Aplicar'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Progress indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Row(
              children: [
                Icon(
                  pointsWithCoords >= AppConstants.minCalibrationPoints
                      ? Icons.check_circle
                      : Icons.info_outline,
                  color: pointsWithCoords >= AppConstants.minCalibrationPoints
                      ? Colors.green
                      : Colors.orange,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$pointsWithCoords/${AppConstants.minCalibrationPoints} pontos calibrados. '
                    'Toque na imagem para adicionar pontos de referência.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),

          // Image with calibration points
          Expanded(
            child: GestureDetector(
              onTapDown: _onTapImage,
              child: InteractiveViewer(
                transformationController: _transformationController,
                minScale: 0.5,
                maxScale: 5.0,
                child: Stack(
                  children: [
                    if (imagePath != null)
                      Image.file(
                        File(imagePath),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.canvasBackground,
                          child: const Center(
                            child: Text('Erro ao carregar imagem'),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: AppColors.canvasBackground,
                        child: const Center(
                          child: Text('Nenhuma imagem base'),
                        ),
                      ),
                    // Calibration points overlay
                    ..._points.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final point = entry.value;
                      final isSelected = idx == _selectedPointIndex;
                      return Positioned(
                        left: point.imageX - 12,
                        top: point.imageY - 12,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _selectedPointIndex = idx;
                            _isEditingRealCoords = !point.hasRealCoordinates;
                            if (point.hasRealCoordinates) {
                              _realXController.text = point.realX.toString();
                              _realYController.text = point.realY.toString();
                            }
                          }),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: point.hasRealCoordinates
                                  ? AppColors.calibrationPoint.withOpacity(0.8)
                                  : Colors.grey.withOpacity(0.8),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '${idx + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),

          // Bottom panel
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isEditingRealCoords && _selectedPointIndex != null) ...[
                  Text(
                    'Coordenadas reais do ponto ${_selectedPointIndex! + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _realXController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'X (metros)',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _realYController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Y (metros)',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _saveRealCoords,
                        icon: const Icon(Icons.check),
                      ),
                      IconButton(
                        onPressed: _deleteSelectedPoint,
                        icon: const Icon(Icons.delete, color: Colors.red),
                      ),
                    ],
                  ),
                ] else if (_selectedPointIndex != null) ...[
                  Text(
                    'Ponto ${_selectedPointIndex! + 1}: '
                    '(${_points[_selectedPointIndex!].realX?.toStringAsFixed(2) ?? "?"}, '
                    '${_points[_selectedPointIndex!].realY?.toStringAsFixed(2) ?? "?"}) m',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => setState(() => _isEditingRealCoords = true),
                        child: const Text('Editar coordenadas'),
                      ),
                      TextButton(
                        onPressed: _deleteSelectedPoint,
                        child: const Text('Remover', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ],
                if (_calibrationError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _calibrationError!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ],
                if (_result != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Text('Calibração concluída!',
                            style: TextStyle(
                                color: Colors.green[700],
                                fontWeight: FontWeight.bold)),
                        Text(
                          'Tipo: ${_result!.isHomographic ? "Homográfica" : "Afim"} · '
                          'Erro: ${_result!.residualError.toStringAsFixed(3)}m · '
                          'Escala: ${_result!.scale.toStringAsFixed(3)} · '
                          'Rotação: ${_result!.rotationDegrees.toStringAsFixed(1)}°',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: pointsWithCoords >= AppConstants.minCalibrationPoints
                        ? _performCalibration
                        : null,
                    child: const Text('Calibrar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
