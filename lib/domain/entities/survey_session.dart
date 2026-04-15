import 'measurement_point.dart';

enum SurveyMode { manual, automatic }

enum SurveyStatus { idle, running, paused, completed }

class SurveySession {
  final String id;
  final String projectId;
  final String? targetSsid;
  final String? targetBssid;
  final SurveyMode mode;
  final SurveyStatus status;
  final DateTime startTime;
  final DateTime? endTime;
  final List<MeasurementPoint> measurements;
  final double autoCollectDistanceMeters;

  const SurveySession({
    required this.id,
    required this.projectId,
    this.targetSsid,
    this.targetBssid,
    this.mode = SurveyMode.manual,
    this.status = SurveyStatus.idle,
    required this.startTime,
    this.endTime,
    this.measurements = const [],
    this.autoCollectDistanceMeters = 1.0,
  });

  SurveySession copyWith({
    String? id,
    String? projectId,
    String? targetSsid,
    String? targetBssid,
    SurveyMode? mode,
    SurveyStatus? status,
    DateTime? startTime,
    DateTime? endTime,
    List<MeasurementPoint>? measurements,
    double? autoCollectDistanceMeters,
  }) =>
      SurveySession(
        id: id ?? this.id,
        projectId: projectId ?? this.projectId,
        targetSsid: targetSsid ?? this.targetSsid,
        targetBssid: targetBssid ?? this.targetBssid,
        mode: mode ?? this.mode,
        status: status ?? this.status,
        startTime: startTime ?? this.startTime,
        endTime: endTime ?? this.endTime,
        measurements: measurements ?? this.measurements,
        autoCollectDistanceMeters:
            autoCollectDistanceMeters ?? this.autoCollectDistanceMeters,
      );

  int get measurementCount => measurements.length;

  double get averageRssi {
    if (measurements.isEmpty) return 0;
    return measurements.map((m) => m.rssi).reduce((a, b) => a + b) /
        measurements.length;
  }

  int get minRssi => measurements.isEmpty
      ? 0
      : measurements.map((m) => m.rssi).reduce((a, b) => a < b ? a : b);

  int get maxRssi => measurements.isEmpty
      ? 0
      : measurements.map((m) => m.rssi).reduce((a, b) => a > b ? a : b);

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'targetSsid': targetSsid,
        'targetBssid': targetBssid,
        'mode': mode.name,
        'status': status.name,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'measurements': measurements.map((m) => m.toJson()).toList(),
        'autoCollectDistanceMeters': autoCollectDistanceMeters,
      };

  factory SurveySession.fromJson(Map<String, dynamic> json) => SurveySession(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        targetSsid: json['targetSsid'] as String?,
        targetBssid: json['targetBssid'] as String?,
        mode: SurveyMode.values.firstWhere((e) => e.name == json['mode']),
        status:
            SurveyStatus.values.firstWhere((e) => e.name == json['status']),
        startTime: DateTime.parse(json['startTime'] as String),
        endTime: json['endTime'] != null
            ? DateTime.parse(json['endTime'] as String)
            : null,
        measurements: (json['measurements'] as List<dynamic>)
            .map((e) => MeasurementPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        autoCollectDistanceMeters:
            (json['autoCollectDistanceMeters'] as num?)?.toDouble() ?? 1.0,
      );
}
