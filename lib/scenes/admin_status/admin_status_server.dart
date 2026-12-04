import 'package:core/core.dart';

abstract interface class AdminStatusServer {
  /// `GET /admin/status`.
  Future<ServerStatus> status();
}

class DefaultAdminStatusServer implements AdminStatusServer {
  DefaultAdminStatusServer({required AdminMonitoringRepository monitoring}) : _monitoring = monitoring;
  final AdminMonitoringRepository _monitoring;

  @override
  Future<ServerStatus> status() => _monitoring.status();
}
