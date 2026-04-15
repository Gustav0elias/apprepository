import 'dart:async';
import '../../core/math/vector2d.dart';

/// Abstract interface for user position tracking within the floor plan.
/// Decouples positioning strategy from survey logic.
enum PositionSource { manual, ar, hybrid }

abstract class PositionProvider {
  PositionSource get source;
  Vector2D? get currentPosition;
  Stream<Vector2D> get positionStream;
  void updateManualPosition(Vector2D position);
  void dispose();
}

/// Manual positioning: user taps on map to update position.
class ManualPositionProvider implements PositionProvider {
  @override
  final PositionSource source = PositionSource.manual;

  Vector2D? _current;
  final _controller = StreamController<Vector2D>.broadcast();

  @override
  Vector2D? get currentPosition => _current;

  @override
  Stream<Vector2D> get positionStream => _controller.stream;

  @override
  void updateManualPosition(Vector2D position) {
    _current = position;
    _controller.add(position);
  }

  @override
  void dispose() => _controller.close();
}

/// AR-based positioning: uses AR tracking to update position.
/// Requires SpatialCaptureService to be active.
class ArPositionProvider implements PositionProvider {
  @override
  final PositionSource source = PositionSource.ar;

  Vector2D? _current;
  final _controller = StreamController<Vector2D>.broadcast();

  @override
  Vector2D? get currentPosition => _current;

  @override
  Stream<Vector2D> get positionStream => _controller.stream;

  void updateFromArPose(double x, double z) {
    _current = Vector2D(x, z);
    _controller.add(_current!);
  }

  @override
  void updateManualPosition(Vector2D position) {
    _current = position;
    _controller.add(position);
  }

  @override
  void dispose() => _controller.close();
}
