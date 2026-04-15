import 'dart:io';
import '../../domain/entities/access_point_snapshot.dart';
import '../../domain/repositories/wifi_repository.dart';
import '../../platform/wifi/wifi_scanner_service.dart';
import '../../platform/wifi/android_wifi_scanner.dart';
import '../../platform/wifi/ios_wifi_scanner.dart';

class WifiRepositoryImpl implements WifiRepository {
  late final WifiScannerService _scanner;

  WifiRepositoryImpl() {
    _scanner = Platform.isAndroid ? AndroidWifiScanner() : IosWifiScanner();
  }

  WifiRepositoryImpl.withScanner(this._scanner);

  @override
  Future<bool> isAvailable() => _scanner.isAvailable();

  @override
  Future<bool> requestPermissions() => _scanner.requestPermissions();

  @override
  Future<List<AccessPointSnapshot>> scanNetworks() => _scanner.scan();

  @override
  Future<AccessPointSnapshot?> getCurrentConnection() =>
      _scanner.getCurrentConnection();

  @override
  Stream<List<AccessPointSnapshot>> get scanStream => _scanner.continuousScan;
}
