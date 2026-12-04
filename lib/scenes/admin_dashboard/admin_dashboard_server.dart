import 'package:core/core.dart';

abstract interface class AdminDashboardServer {
  /// `GET /admin/dashboard/summary` e `GET /admin/dashboard/rankings` do período.
  Future<(DashboardSummary, DashboardRankings)> load(DashboardPeriod period);
}

class DefaultAdminDashboardServer implements AdminDashboardServer {
  DefaultAdminDashboardServer({required AdminMonitoringRepository monitoring}) : _monitoring = monitoring;
  final AdminMonitoringRepository _monitoring;

  @override
  Future<(DashboardSummary, DashboardRankings)> load(DashboardPeriod period) async =>
      (await _monitoring.summary(period), await _monitoring.rankings(period));
}
