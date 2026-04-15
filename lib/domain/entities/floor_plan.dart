import 'vertex.dart';
import 'wall_segment.dart';
import 'calibration_point.dart';
import 'distance_constraint.dart';

enum FloorPlanSource { manual, arScan }

class CalibrationData {
  final List<CalibrationPoint> points;
  final List<DistanceConstraint> distanceConstraints;
  final List<double>? transformMatrix;
  final double? residualError;
  final bool isHomographic;

  const CalibrationData({
    this.points = const [],
    this.distanceConstraints = const [],
    this.transformMatrix,
    this.residualError,
    this.isHomographic = false,
  });

  bool get isCalibrated => transformMatrix != null && points.length >= 8;

  Map<String, dynamic> toJson() => {
        'points': points.map((p) => p.toJson()).toList(),
        'distanceConstraints': distanceConstraints.map((d) => d.toJson()).toList(),
        'transformMatrix': transformMatrix,
        'residualError': residualError,
        'isHomographic': isHomographic,
      };

  factory CalibrationData.fromJson(Map<String, dynamic> json) => CalibrationData(
        points: (json['points'] as List<dynamic>?)
                ?.map((e) => CalibrationPoint.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        distanceConstraints: (json['distanceConstraints'] as List<dynamic>?)
                ?.map((e) => DistanceConstraint.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        transformMatrix: (json['transformMatrix'] as List<dynamic>?)
            ?.map((e) => (e as num).toDouble())
            .toList(),
        residualError: (json['residualError'] as num?)?.toDouble(),
        isHomographic: json['isHomographic'] as bool? ?? false,
      );
}

class FloorPlan {
  final String id;
  final String name;
  final FloorPlanSource source;
  final double unitScale;
  final Map<String, Vertex> vertices;
  final List<WallSegment> walls;
  final List<Vertex> outline;
  final String? baseImagePath;
  final int? imageWidth;
  final int? imageHeight;
  final CalibrationData calibration;
  final DateTime createdAt;
  final DateTime updatedAt;

  const FloorPlan({
    required this.id,
    required this.name,
    this.source = FloorPlanSource.manual,
    this.unitScale = 1.0,
    this.vertices = const {},
    this.walls = const [],
    this.outline = const [],
    this.baseImagePath,
    this.imageWidth,
    this.imageHeight,
    required this.calibration,
    required this.createdAt,
    required this.updatedAt,
  });

  FloorPlan copyWith({
    String? id,
    String? name,
    FloorPlanSource? source,
    double? unitScale,
    Map<String, Vertex>? vertices,
    List<WallSegment>? walls,
    List<Vertex>? outline,
    String? baseImagePath,
    int? imageWidth,
    int? imageHeight,
    CalibrationData? calibration,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      FloorPlan(
        id: id ?? this.id,
        name: name ?? this.name,
        source: source ?? this.source,
        unitScale: unitScale ?? this.unitScale,
        vertices: vertices ?? this.vertices,
        walls: walls ?? this.walls,
        outline: outline ?? this.outline,
        baseImagePath: baseImagePath ?? this.baseImagePath,
        imageWidth: imageWidth ?? this.imageWidth,
        imageHeight: imageHeight ?? this.imageHeight,
        calibration: calibration ?? this.calibration,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  double get totalWallLength {
    double total = 0;
    for (final wall in walls) {
      total += wall.length(vertices);
    }
    return total;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'source': source.name,
        'unitScale': unitScale,
        'vertices': vertices.map((k, v) => MapEntry(k, v.toJson())),
        'walls': walls.map((w) => w.toJson()).toList(),
        'outline': outline.map((v) => v.toJson()).toList(),
        'baseImagePath': baseImagePath,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
        'calibration': calibration.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory FloorPlan.fromJson(Map<String, dynamic> json) => FloorPlan(
        id: json['id'] as String,
        name: json['name'] as String,
        source: FloorPlanSource.values.firstWhere(
          (e) => e.name == json['source'],
          orElse: () => FloorPlanSource.manual,
        ),
        unitScale: (json['unitScale'] as num?)?.toDouble() ?? 1.0,
        vertices: (json['vertices'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, Vertex.fromJson(v as Map<String, dynamic>)),
            ) ??
            {},
        walls: (json['walls'] as List<dynamic>?)
                ?.map((e) => WallSegment.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        outline: (json['outline'] as List<dynamic>?)
                ?.map((e) => Vertex.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        baseImagePath: json['baseImagePath'] as String?,
        imageWidth: json['imageWidth'] as int?,
        imageHeight: json['imageHeight'] as int?,
        calibration: json['calibration'] != null
            ? CalibrationData.fromJson(json['calibration'] as Map<String, dynamic>)
            : const CalibrationData(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
