import '../../core/math/vector2d.dart';

/// Abstract interface for AR spatial capture.
/// Implementations wrap ARCore (Android) and ARKit (iOS) via platform channels.
abstract class SpatialCaptureService {
  Future<bool> isAvailable();
  Future<void> startSession();
  Future<void> stopSession();
  Stream<ArFrame> get frameStream;
  void dispose();
}

/// Abstract interface for plane detection from AR data.
abstract class PlaneDetectionService {
  List<DetectedPlane> get detectedPlanes;
  Stream<DetectedPlane> get planeStream;
}

/// Abstract interface for reconstructing 2D floor plan from AR 3D data.
abstract class FloorReconstructionService {
  /// Takes 3D point cloud and detected planes, returns simplified 2D wall segments.
  List<(Vector2D, Vector2D)> reconstructWalls(
    List<Ar3DPoint> points,
    List<DetectedPlane> planes,
  );
}

class ArFrame {
  final List<Ar3DPoint> pointCloud;
  final List<DetectedPlane> planes;
  final ArPose cameraPose;
  final DateTime timestamp;

  const ArFrame({
    required this.pointCloud,
    required this.planes,
    required this.cameraPose,
    required this.timestamp,
  });
}

class Ar3DPoint {
  final double x;
  final double y;
  final double z;
  final double confidence;

  const Ar3DPoint(this.x, this.y, this.z, {this.confidence = 1.0});

  Vector2D toTopDown() => Vector2D(x, z); // Project to XZ plane (top-down)
}

class DetectedPlane {
  final String id;
  final PlaneType type;
  final ArPose pose;
  final double width;
  final double height;
  final List<Ar3DPoint> boundary;

  const DetectedPlane({
    required this.id,
    required this.type,
    required this.pose,
    required this.width,
    required this.height,
    this.boundary = const [],
  });
}

enum PlaneType { horizontal, vertical, unknown }

class ArPose {
  final double x, y, z;
  final double qx, qy, qz, qw;

  const ArPose({
    required this.x,
    required this.y,
    required this.z,
    this.qx = 0,
    this.qy = 0,
    this.qz = 0,
    this.qw = 1,
  });
}
