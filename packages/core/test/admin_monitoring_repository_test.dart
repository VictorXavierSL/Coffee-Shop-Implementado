import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 027 T005: o repositório lê o que o simulador devolve.
void main() {
  late AdminMonitoringRepository repo;

  setUp(() async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault())
        .login(identifier: 'admin', password: '123456');
    repo = AdminMonitoringRepository(api: api);
  });

  test('resumo de Hoje com a série por hora; 30 dias por dia; lucro fecha', () async {
    final today = await repo.summary(const DashboardPeriod.today());
    expect((today.hourly, today.series.length), (true, 24));
    expect(today.orders, greaterThanOrEqualTo(3), reason: 'pedidos do dia do seed');
    final month = await repo.summary(const DashboardPeriod(DashboardPeriodKind.month));
    expect((month.hourly, month.series.length), (false, 30));
    expect(month.profit, closeTo(month.revenue - month.refunds - month.cost, 0.001));
  });

  test('intervalo vai como datas; rankings, regiões e status', () async {
    final custom = DashboardPeriod(DashboardPeriodKind.custom, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 30));
    expect(custom.query, {'period': 'custom', 'from': '2026-11-01', 'to': '2026-11-30'});
    final summary = await repo.summary(custom);
    expect(summary.series.length, 30);

    final rankings = await repo.rankings(custom);
    expect(rankings.mostOrdered, isNotEmpty);
    expect(rankings.bestRated.every((b) => b.count >= 3), isTrue);

    final regions = await repo.regions(custom);
    expect(regions.districts.first.name, 'Plano Diretor Norte');
    expect(regions.districts.first.hasCenter, isTrue);
    expect(regions.pickUp.orders, greaterThan(0));

    final status = await repo.status();
    expect(status.services.map((s) => s.id), containsAll(['server', 'database', 'map', 'cep']));
    expect(status.services.firstWhere((s) => s.id == 'cep').state, ServiceState.fallback);
  });
}
