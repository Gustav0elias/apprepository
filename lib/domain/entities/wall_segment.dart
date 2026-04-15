import 'vertex.dart';

enum WallMaterial { concrete, drywall, brick, glass, wood, unknown }

class WallSegment {
  final String id;
  final String startVertexId;
  final String endVertexId;
  final double thickness;
  final WallMaterial material;

  const WallSegment({
    required this.id,
    required this.startVertexId,
    required this.endVertexId,
    this.thickness = 0.15,
    this.material = WallMaterial.unknown,
  });

  WallSegment copyWith({
    String? id,
    String? startVertexId,
    String? endVertexId,
    double? thickness,
    WallMaterial? material,
  }) =>
      WallSegment(
        id: id ?? this.id,
        startVertexId: startVertexId ?? this.startVertexId,
        endVertexId: endVertexId ?? this.endVertexId,
        thickness: thickness ?? this.thickness,
        material: material ?? this.material,
      );

  double length(Map<String, Vertex> vertices) {
    final start = vertices[startVertexId];
    final end = vertices[endVertexId];
    if (start == null || end == null) return 0;
    return start.distanceTo(end);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'startVertexId': startVertexId,
        'endVertexId': endVertexId,
        'thickness': thickness,
        'material': material.name,
      };

  factory WallSegment.fromJson(Map<String, dynamic> json) => WallSegment(
        id: json['id'] as String,
        startVertexId: json['startVertexId'] as String,
        endVertexId: json['endVertexId'] as String,
        thickness: (json['thickness'] as num?)?.toDouble() ?? 0.15,
        material: WallMaterial.values.firstWhere(
          (e) => e.name == json['material'],
          orElse: () => WallMaterial.unknown,
        ),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is WallSegment && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
