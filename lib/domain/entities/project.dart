import 'floor_plan.dart';
import 'survey_session.dart';
import 'heatmap_layer.dart';

class Project {
  final String id;
  final String name;
  final String? description;
  final FloorPlan floorPlan;
  final List<SurveySession> sessions;
  final List<HeatmapLayer> heatmaps;
  final String? thumbnailPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Project({
    required this.id,
    required this.name,
    this.description,
    required this.floorPlan,
    this.sessions = const [],
    this.heatmaps = const [],
    this.thumbnailPath,
    required this.createdAt,
    required this.updatedAt,
  });

  Project copyWith({
    String? id,
    String? name,
    String? description,
    FloorPlan? floorPlan,
    List<SurveySession>? sessions,
    List<HeatmapLayer>? heatmaps,
    String? thumbnailPath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) =>
      Project(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        floorPlan: floorPlan ?? this.floorPlan,
        sessions: sessions ?? this.sessions,
        heatmaps: heatmaps ?? this.heatmaps,
        thumbnailPath: thumbnailPath ?? this.thumbnailPath,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  int get totalMeasurements =>
      sessions.fold(0, (sum, s) => sum + s.measurementCount);

  SurveySession? get latestSession =>
      sessions.isEmpty ? null : sessions.last;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'floorPlan': floorPlan.toJson(),
        'sessions': sessions.map((s) => s.toJson()).toList(),
        'heatmaps': heatmaps.map((h) => h.toJson()).toList(),
        'thumbnailPath': thumbnailPath,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        floorPlan:
            FloorPlan.fromJson(json['floorPlan'] as Map<String, dynamic>),
        sessions: (json['sessions'] as List<dynamic>?)
                ?.map(
                    (e) => SurveySession.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        heatmaps: (json['heatmaps'] as List<dynamic>?)
                ?.map(
                    (e) => HeatmapLayer.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        thumbnailPath: json['thumbnailPath'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
