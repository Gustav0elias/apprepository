import 'dart:async';
import 'dart:io';
import 'package:wifi_scan/wifi_scan.dart';
import 'package:network_info_plus/network_info_plus.dart';
import '../../domain/entities/access_point_snapshot.dart';
import 'wifi_scanner_service.dart';

/// Android implementation using WiFiScan plugin.
/// Handles permission requests and scan throttling.
class AndroidWifiScanner implements WifiScannerService {
  final WiFiScan _wifiScan = WiFiScan.instance;
  final NetworkInfo _networkInfo = NetworkInfo();
  StreamController<List<AccessPointSnapshot>>? _scanController;

  @override
  Future<bool> isAvailable() async {
    if (!Platform.isAndroid) return false;
    final can = await _wifiScan.canStartScan();
    return can == CanStartScan.yes;
  }

  @override
  Future<bool> requestPermissions() async {
    final can = await _wifiScan.canStartScan(askPermissions: true);
    return can == CanStartScan.yes;
  }

  @override
  Future<List<AccessPointSnapshot>> scan() async {
    final canScan = await _wifiScan.canStartScan();
    if (canScan != CanStartScan.yes) return [];

    await _wifiScan.startScan();
    final canGet = await _wifiScan.canGetScannedResults();
    if (canGet != CanGetScannedResults.yes) return [];

    final results = await _wifiScan.getScannedResults();
    return results.map(_mapResult).toList();
  }

  @override
  Future<AccessPointSnapshot?> getCurrentConnection() async {
    final ssid = await _networkInfo.getWifiName();
    final bssid = await _networkInfo.getWifiBSSID();
    if (ssid == null || bssid == null) return null;

    final results = await scan();
    return results.cast<AccessPointSnapshot?>().firstWhere(
          (ap) => ap?.bssid == bssid,
          orElse: () => null,
        );
  }

  @override
  Stream<List<AccessPointSnapshot>> get continuousScan {
    _scanController ??= StreamController<List<AccessPointSnapshot>>.broadcast();

    _wifiScan.onScannedResultsAvailable.listen((results) {
      _scanController?.add(results.map(_mapResult).toList());
    });

    return _scanController!.stream;
  }

  AccessPointSnapshot _mapResult(WiFiAccessPoint ap) {
    return AccessPointSnapshot(
      ssid: ap.ssid,
      bssid: ap.bssid,
      rssi: ap.level,
      frequency: ap.frequency,
      channel: _frequencyToChannel(ap.frequency),
      security: _parseCapabilities(ap.capabilities),
      timestamp: DateTime.now(),
    );
  }

  SecurityType _parseCapabilities(String capabilities) {
    if (capabilities.contains('WPA3')) return SecurityType.wpa3;
    if (capabilities.contains('WPA2')) return SecurityType.wpa2;
    if (capabilities.contains('WPA')) return SecurityType.wpa;
    if (capabilities.contains('WEP')) return SecurityType.wep;
    return SecurityType.open;
  }

  int _frequencyToChannel(int freq) {
    if (freq >= 2412 && freq <= 2484) {
      if (freq == 2484) return 14;
      return ((freq - 2412) / 5 + 1).round();
    }
    if (freq >= 5170 && freq <= 5825) {
      return ((freq - 5000) / 5).round();
    }
    return 0;
  }

  @override
  void dispose() {
    _scanController?.close();
    _scanController = null;
  }
}
