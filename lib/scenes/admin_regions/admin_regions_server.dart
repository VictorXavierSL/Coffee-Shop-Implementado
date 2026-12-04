import 'package:core/core.dart';

abstract interface class AdminRegionsServer {
  /// `GET /admin/dashboard/regions` do período.
  Future<DashboardRegions> regions(DashboardPeriod period);
}

class DefaultAdminRegionsServer implements AdminRegionsServer {
  DefaultAdminRegionsServer({required AdminMonitoringRepository monitoring}) : _monitoring = monitoring;
  final AdminMonitoringRepository _monitoring;

  @override
  Future<DashboardRegions> regions(DashboardPeriod period) => _monitoring.regions(period);
}
