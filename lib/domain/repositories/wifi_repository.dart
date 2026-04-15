import '../entities/access_point_snapshot.dart';

abstract class WifiRepository {
  Future<bool> isAvailable();
  Future<bool> requestPermissions();
  Future<List<AccessPointSnapshot>> scanNetworks();
  Future<AccessPointSnapshot?> getCurrentConnection();
  Stream<List<AccessPointSnapshot>> get scanStream;
}
