import '../api/api_client.dart';
import '../models/admin_monitoring_models.dart';

/// Monitoramento do Painel de ADM (027): dashboard (resumo, rankings e regiões) e status do
/// servidor. Todo cálculo é do servidor (FR-006); aqui só se pede e se lê.
class AdminMonitoringRepository {
  AdminMonitoringRepository({required ApiClient api}) : _api = api;
  final ApiClient _api;

  Future<DashboardSummary> summary(DashboardPeriod period) async =>
      DashboardSummary.fromJson((await _api.get('/admin/dashboard/summary', query: period.query))!);

  Future<DashboardRankings> rankings(DashboardPeriod period) async =>
      DashboardRankings.fromJson((await _api.get('/admin/dashboard/rankings', query: period.query))!);

  Future<DashboardRegions> regions(DashboardPeriod period) async =>
      DashboardRegions.fromJson((await _api.get('/admin/dashboard/regions', query: period.query))!);

  Future<ServerStatus> status() async => ServerStatus.fromJson((await _api.get('/admin/status'))!);
}
