enum SecurityType { open, wep, wpa, wpa2, wpa3, unknown }

enum FrequencyBand { band2_4GHz, band5GHz, band6GHz, unknown }

class AccessPointSnapshot {
  final String ssid;
  final String bssid;
  final int rssi;
  final int frequency;
  final int? channel;
  final SecurityType security;
  final DateTime timestamp;

  const AccessPointSnapshot({
    required this.ssid,
    required this.bssid,
    required this.rssi,
    required this.frequency,
    this.channel,
    this.security = SecurityType.unknown,
    required this.timestamp,
  });

  FrequencyBand get band {
    if (frequency >= 2400 && frequency <= 2500) return FrequencyBand.band2_4GHz;
    if (frequency >= 5150 && frequency <= 5850) return FrequencyBand.band5GHz;
    if (frequency >= 5925 && frequency <= 7125) return FrequencyBand.band6GHz;
    return FrequencyBand.unknown;
  }

  int get derivedChannel {
    if (channel != null) return channel!;
    if (band == FrequencyBand.band2_4GHz) {
      return ((frequency - 2412) / 5 + 1).round().clamp(1, 14);
    }
    if (band == FrequencyBand.band5GHz) {
      return ((frequency - 5000) / 5).round();
    }
    return 0;
  }

  Map<String, dynamic> toJson() => {
        'ssid': ssid,
        'bssid': bssid,
        'rssi': rssi,
        'frequency': frequency,
        'channel': channel,
        'security': security.name,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AccessPointSnapshot.fromJson(Map<String, dynamic> json) =>
      AccessPointSnapshot(
        ssid: json['ssid'] as String,
        bssid: json['bssid'] as String,
        rssi: json['rssi'] as int,
        frequency: json['frequency'] as int,
        channel: json['channel'] as int?,
        security: SecurityType.values.firstWhere(
          (e) => e.name == json['security'],
          orElse: () => SecurityType.unknown,
        ),
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}
