import 'dart:async';
import '../../domain/entities/access_point_snapshot.dart';
import 'wifi_scanner_service.dart';

/// iOS Wi-Fi scanner implementation.
///
/// LIMITATIONS:
/// - iOS does not allow scanning for nearby Wi-Fi networks via public APIs.
/// - Only the currently connected network info is available via NEHotspotNetwork.
/// - Full scan requires entitlement (NEHotspotHelper) which is restricted.
/// - This adapter provides limited functionality based on platform constraints.
/// - For full functionality, use on Android.
class IosWifiScanner implements WifiScannerService {
  @override
  Future<bool> isAvailable() async => true; // Limited to current connection

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<List<AccessPointSnapshot>> scan() async {
    // iOS does not support scanning nearby networks via public API.
    // Return current connection if available.
    final current = await getCurrentConnection();
    return current != null ? [current] : [];
  }

  @override
  Future<AccessPointSnapshot?> getCurrentConnection() async {
    // Would use NEHotspotNetwork or CNCopyCurrentNetworkInfo (deprecated).
    // This requires platform channel implementation in native Swift code.
    // See ios/Runner/WifiPlugin.swift for the native side.
    return null; // Placeholder: implement via platform channel
  }

  @override
  Stream<List<AccessPointSnapshot>> get continuousScan {
    // Periodic polling of current connection
    return Stream.periodic(const Duration(seconds: 2), (_) async {
      return await scan();
    }).asyncMap((future) => future);
  }

  @override
  void dispose() {}
}
