import 'access_point_snapshot.dart';

class MeasurementPoint {
  final String id;
  final double x;
  final double y;
  final int rssi;
  final String? ssid;
  final String? bssid;
  final DateTime timestamp;
  final List<AccessPointSnapshot> visibleNetworks;

  const MeasurementPoint({
    required this.id,
    required this.x,
    required this.y,
    required this.rssi,
    this.ssid,
    this.bssid,
    required this.timestamp,
    this.visibleNetworks = const [],
  });

  MeasurementPoint copyWith({
    String? id,
    double? x,
    double? y,
    int? rssi,
    String? ssid,
    String? bssid,
    DateTime? timestamp,
    List<AccessPointSnapshot>? visibleNetworks,
  }) =>
      MeasurementPoint(
        id: id ?? this.id,
        x: x ?? this.x,
        y: y ?? this.y,
        rssi: rssi ?? this.rssi,
        ssid: ssid ?? this.ssid,
        bssid: bssid ?? this.bssid,
        timestamp: timestamp ?? this.timestamp,
        visibleNetworks: visibleNetworks ?? this.visibleNetworks,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'x': x,
        'y': y,
        'rssi': rssi,
        'ssid': ssid,
        'bssid': bssid,
        'timestamp': timestamp.toIso8601String(),
        'visibleNetworks': visibleNetworks.map((n) => n.toJson()).toList(),
      };

  factory MeasurementPoint.fromJson(Map<String, dynamic> json) =>
      MeasurementPoint(
        id: json['id'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        rssi: json['rssi'] as int,
        ssid: json['ssid'] as String?,
        bssid: json['bssid'] as String?,
        timestamp: DateTime.parse(json['timestamp'] as String),
        visibleNetworks: (json['visibleNetworks'] as List<dynamic>?)
                ?.map((e) =>
                    AccessPointSnapshot.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
