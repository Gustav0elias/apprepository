import '../../domain/entities/access_point_snapshot.dart';

/// Abstract Wi-Fi scanner service.
/// Platform-specific implementations handle Android/iOS differences.
abstract class WifiScannerService {
  Future<bool> isAvailable();
  Future<bool> requestPermissions();
  Future<List<AccessPointSnapshot>> scan();
  Future<AccessPointSnapshot?> getCurrentConnection();
  Stream<List<AccessPointSnapshot>> get continuousScan;
  void dispose();
}
