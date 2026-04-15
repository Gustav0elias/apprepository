import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/signal_utils.dart';
import '../../../domain/entities/vertex.dart' as domain;
import '../../../domain/entities/wall_segment.dart';
import '../../../domain/entities/measurement_point.dart';
import '../../../domain/entities/survey_session.dart';
import '../../../domain/entities/access_point_snapshot.dart';
import '../../providers/providers.dart';

class SurveyScreen extends ConsumerStatefulWidget {
  final String projectId;
  const SurveyScreen({super.key, required this.projectId});

  @override
  ConsumerState<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends ConsumerState<SurveyScreen> {
  static const _uuid = Uuid();
  final _transformationController = TransformationController();

  SurveySession? _session;
  List<MeasurementPoint> _measurements = [];
  SurveyStatus _status = SurveyStatus.idle;
  SurveyMode _mode = SurveyMode.manual;
  AccessPointSnapshot? _currentConnection;
  List<AccessPointSnapshot> _visibleNetworks = [];
  int _currentRssi = -100;
  StreamSubscription? _scanSubscription;

  Timer? _autoCollectTimer;
  Offset? _userPosition;

  @override
  void initState() {
    super.initState();
    _initWifi();
  }

  Future<void> _initWifi() async {
    final wifi = ref.read(wifiRepositoryProvider);
    final available = await wifi.isAvailable();
    if (!available) {
      await wifi.requestPermissions();
    }
  }

  void _startSurvey() {
    final wifi = ref.read(wifiRepositoryProvider);

    setState(() {
      _session = SurveySession(
        id: _uuid.v4(),
        projectId: widget.projectId,
        mode: _mode,
        status: SurveyStatus.running,
        startTime: DateTime.now(),
      );
      _status = SurveyStatus.running;
      _measurements = [];
    });

    _scanSubscription = wifi.scanStream.listen((networks) {
      if (!mounted) return;
      setState(() {
        _visibleNetworks = networks;
        if (networks.isNotEmpty) {
          _currentConnection = networks.first;
          _currentRssi = networks.first.rssi;
        }
      });
    });

    if (_mode == SurveyMode.automatic) {
      _autoCollectTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _autoCollect(),
      );
    }
  }

  void _pauseSurvey() {
    setState(() => _status = SurveyStatus.paused);
    _autoCollectTimer?.cancel();
  }

  void _resumeSurvey() {
    setState(() => _status = SurveyStatus.running);
    if (_mode == SurveyMode.automatic) {
      _autoCollectTimer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _autoCollect(),
      );
    }
  }

  void _stopSurvey() {
    _autoCollectTimer?.cancel();
    _scanSubscription?.cancel();

    final completedSession = _session?.copyWith(
      status: SurveyStatus.completed,
      endTime: DateTime.now(),
      measurements: _measurements,
    );

    if (completedSession != null) {
      _saveSession(completedSession);
    }

    setState(() {
      _status = SurveyStatus.completed;
      _session = completedSession;
    });
  }

  void _saveSession(SurveySession session) {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    final sessions = List<SurveySession>.from(project.sessions)..add(session);
    final updated = project.copyWith(
      sessions: sessions,
      updatedAt: DateTime.now(),
    );
    ref.read(currentProjectProvider.notifier).state = updated;
    ref.read(projectRepositoryProvider).saveProject(updated);
  }

  void _collectManualPoint(TapDownDetails details) {
    if (_status != SurveyStatus.running) return;

    final pos = _transformationController.toScene(details.localPosition);
    _addMeasurement(pos.dx, pos.dy);
  }

  void _autoCollect() {
    if (_status != SurveyStatus.running || _userPosition == null) return;
    _addMeasurement(_userPosition!.dx, _userPosition!.dy);
  }

  void _addMeasurement(double x, double y) async {
    final wifi = ref.read(wifiRepositoryProvider);
    final networks = await wifi.scanNetworks();
    final current = await wifi.getCurrentConnection();
    final rssi = current?.rssi ?? _currentRssi;

    final point = MeasurementPoint(
      id: _uuid.v4(),
      x: x,
      y: y,
      rssi: rssi,
      ssid: current?.ssid,
      bssid: current?.bssid,
      timestamp: DateTime.now(),
      visibleNetworks: networks,
    );

    setState(() {
      _measurements.add(point);
      _currentRssi = rssi;
      _visibleNetworks = networks;
    });
  }

  @override
  void dispose() {
    _autoCollectTimer?.cancel();
    _scanSubscription?.cancel();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const SizedBox.shrink();

    final quality = classifySignal(_currentRssi);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Survey Wi-Fi'),
        actions: [
          if (_status == SurveyStatus.completed)
            TextButton.icon(
              onPressed: () =>
                  context.push('/projects/${widget.projectId}/heatmap'),
              icon: const Icon(Icons.map),
              label: const Text('Heatmap'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Signal info panel
          _SignalPanel(
            rssi: _currentRssi,
            quality: quality,
            ssid: _currentConnection?.ssid ?? '--',
            measurementCount: _measurements.length,
            isRunning: _status == SurveyStatus.running,
          ),

          // Map with measurements
          Expanded(
            child: GestureDetector(
              onTapDown: _mode == SurveyMode.manual ? _collectManualPoint : null,
              child: InteractiveViewer(
                transformationController: _transformationController,
                minScale: 0.2,
                maxScale: 10.0,
                child: CustomPaint(
                  size: const Size(2000, 2000),
                  painter: _SurveyPainter(
                    vertices: project.floorPlan.vertices,
                    walls: project.floorPlan.walls,
                    measurements: _measurements,
                    userPosition: _userPosition,
                  ),
                ),
              ),
            ),
          ),

          // Controls
          _SurveyControls(
            status: _status,
            mode: _mode,
            onModeChanged: (m) => setState(() => _mode = m),
            onStart: _startSurvey,
            onPause: _pauseSurvey,
            onResume: _resumeSurvey,
            onStop: _stopSurvey,
          ),
        ],
      ),
    );
  }
}

class _SignalPanel extends StatelessWidget {
  final int rssi;
  final SignalQuality quality;
  final String ssid;
  final int measurementCount;
  final bool isRunning;

  const _SignalPanel({
    required this.rssi,
    required this.quality,
    required this.ssid,
    required this.measurementCount,
    required this.isRunning,
  });

  @override
  Widget build(BuildContext context) {
    final color = signalQualityColor(quality);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border(bottom: BorderSide(color: color.withOpacity(0.3))),
      ),
      child: Row(
        children: [
          // RSSI indicator
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.2),
              border: Border.all(color: color, width: 3),
            ),
            child: Center(
              child: Text(
                '$rssi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$rssi dBm',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                ),
                Text(
                  signalQualityLabel(quality),
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
                Text('SSID: $ssid',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                '$measurementCount',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text('medições', style: Theme.of(context).textTheme.bodySmall),
              if (isRunning)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'COLETANDO',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SurveyControls extends StatelessWidget {
  final SurveyStatus status;
  final SurveyMode mode;
  final ValueChanged<SurveyMode> onModeChanged;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onStop;

  const _SurveyControls({
    required this.status,
    required this.mode,
    required this.onModeChanged,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
          if (status == SurveyStatus.idle) ...[
            SegmentedButton<SurveyMode>(
              segments: const [
                ButtonSegment(
                  value: SurveyMode.manual,
                  icon: Icon(Icons.touch_app),
                  label: Text('Manual'),
                ),
                ButtonSegment(
                  value: SurveyMode.automatic,
                  icon: Icon(Icons.auto_mode),
                  label: Text('Automático'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) => onModeChanged(s.first),
            ),
            const SizedBox(height: 8),
            Text(
              mode == SurveyMode.manual
                  ? 'Toque no mapa para coletar medições'
                  : 'Medições são coletadas automaticamente ao se mover',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (status == SurveyStatus.idle)
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Iniciar Survey'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 14),
                  ),
                ),
              if (status == SurveyStatus.running) ...[
                FilledButton.tonalIcon(
                  onPressed: onPause,
                  icon: const Icon(Icons.pause),
                  label: const Text('Pausar'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: onStop,
                  icon: const Icon(Icons.stop),
                  label: const Text('Finalizar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
              if (status == SurveyStatus.paused) ...[
                FilledButton.icon(
                  onPressed: onResume,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Retomar'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: onStop,
                  icon: const Icon(Icons.stop),
                  label: const Text('Finalizar'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
              if (status == SurveyStatus.completed)
                const Text('Survey concluído!',
                    style: TextStyle(
                        color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SurveyPainter extends CustomPainter {
  final Map<String, domain.Vertex> vertices;
  final List<WallSegment> walls;
  final List<MeasurementPoint> measurements;
  final Offset? userPosition;

  _SurveyPainter({
    required this.vertices,
    required this.walls,
    required this.measurements,
    this.userPosition,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = AppColors.canvasBackground,
    );

    // Grid
    const gridSize = 50.0;
    final gridPaint = Paint()
      ..color = AppColors.gridColor
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Walls
    final wallPaint = Paint()
      ..color = AppColors.wallColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (final wall in walls) {
      final start = vertices[wall.startVertexId];
      final end = vertices[wall.endVertexId];
      if (start == null || end == null) continue;
      canvas.drawLine(Offset(start.x, start.y), Offset(end.x, end.y), wallPaint);
    }

    // Measurement points
    for (final m in measurements) {
      final quality = classifySignal(m.rssi);
      final color = signalQualityColor(quality);

      canvas.drawCircle(
        Offset(m.x, m.y),
        8,
        Paint()..color = color.withOpacity(0.3),
      );
      canvas.drawCircle(
        Offset(m.x, m.y),
        4,
        Paint()..color = color,
      );
    }

    // User position
    if (userPosition != null) {
      canvas.drawCircle(
        userPosition!,
        12,
        Paint()..color = Colors.blue.withOpacity(0.2),
      );
      canvas.drawCircle(
        userPosition!,
        6,
        Paint()..color = Colors.blue,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SurveyPainter oldDelegate) => true;
}
