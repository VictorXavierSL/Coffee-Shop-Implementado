import 'package:coffee_shop/app/admin_scene.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/admin_dashboard/admin_dashboard_coordinator.dart';
import 'package:coffee_shop/scenes/admin_dashboard/admin_dashboard_server.dart';
import 'package:coffee_shop/scenes/admin_dashboard/admin_dashboard_view_model.dart';
import 'package:coffee_shop/scenes/admin_regions/admin_regions_coordinator.dart';
import 'package:coffee_shop/scenes/admin_regions/admin_regions_server.dart';
import 'package:coffee_shop/scenes/admin_regions/admin_regions_view_model.dart';
import 'package:coffee_shop/scenes/admin_status/admin_status_coordinator.dart';
import 'package:coffee_shop/scenes/admin_status/admin_status_server.dart';
import 'package:coffee_shop/scenes/admin_status/admin_status_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Coordenador único das cenas da 027: anota o que a cena pediu.
class _Coordinator implements AdminDashboardCoordinator, AdminRegionsCoordinator, AdminStatusCoordinator {
  final events = <String>[];
  DateTimeRange? range;

  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  void accessDenied() => events.add('access_denied');
  @override
  void sessionExpired() => events.add('session_expired');
  @override
  Future<String?> askPassword() async => null;
  @override
  Future<bool> confirm({required String title, required String message, required String confirmLabel}) async => false;
  @override
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel = 'Salvar'}) async =>
      null;
  @override
  Future<DateTimeRange?> pickRange({DateTimeRange? initial}) async => range;
  @override
  void openRegions(DashboardPeriod period) => events.add('regions:${period.kind.apiValue}');
  @override
  void openStatus() => events.add('status');
}

/// Status que falha quando pedido (atualização automática sem rede).
class _FlakyStatus implements AdminStatusServer {
  _FlakyStatus(this.inner);
  final AdminStatusServer inner;
  ApiException? fail;

  @override
  Future<ServerStatus> status() async {
    if (fail != null) throw fail!;
    return inner.status();
  }
}

/// 027 T010: ViewModels do dashboard, das regiões e do status contra o simulador.
void main() {
  late AdminMonitoringRepository monitoring;
  late _Coordinator coordinator;

  setUp(() async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault()).login(identifier: 'admin', password: '123456');
    monitoring = AdminMonitoringRepository(api: api);
    coordinator = _Coordinator();
  });
  tearDown(InterScreenEnvironment.reset);

  test('dashboard: Hoje por hora; 30 dias por dia; resumo com lucro e rankings; atalhos', () async {
    final vm = AdminDashboardViewModel(server: DefaultAdminDashboardServer(monitoring: monitoring), coordinator: coordinator);
    await vm.load();
    expect(vm.periodTitle, 'Hoje');
    expect(vm.chart!.points.length, 24);
    expect(vm.chart!.points.first.label, endsWith('h'));
    expect(vm.summaryCard!.rows.last.label, 'Lucro');
    expect(vm.isEmpty, isFalse, reason: 'pedidos do dia do seed');

    await vm.selectPeriod(DashboardPeriodKind.month);
    expect((vm.periodTitle, vm.chart!.points.length), ('Últimos 30 dias', 30));
    expect(vm.chart!.points.first.label, matches(RegExp(r'^\d{2}/\d{2}$')));
    expect(vm.mostOrdered!.entries, isNotEmpty);
    expect(vm.bestRated!.entries.every((e) => e.value.endsWith('★')), isTrue);

    vm.shortcuts.first.onTap!();
    expect(coordinator.events.last, 'regions:30d');
    vm.shortcuts.last.onTap!();
    expect(coordinator.events.last, 'status');
    vm.dispose();
  });

  test('dashboard: intervalo de mais de 1 ano avisa; intervalo válido vira o título; cancelar não muda', () async {
    final vm = AdminDashboardViewModel(server: DefaultAdminDashboardServer(monitoring: monitoring), coordinator: coordinator);
    await vm.load();
    await vm.selectPeriod(DashboardPeriodKind.custom);
    expect(vm.period.kind, DashboardPeriodKind.today, reason: 'cancelou');

    coordinator.range = DateTimeRange(start: DateTime(2024, 1, 1), end: DateTime(2026, 1, 1));
    await vm.selectPeriod(DashboardPeriodKind.custom);
    expect(coordinator.events.last, 'message:Escolha um intervalo de até 1 ano.');

    coordinator.range = DateTimeRange(start: DateTime(2026, 11, 1), end: DateTime(2026, 11, 30));
    await vm.selectPeriod(DashboardPeriodKind.custom);
    expect(vm.periodTitle, '01/11/2026 a 30/11/2026');
    expect(vm.chart!.points.length, 30);
    expect(vm.periodChips.last.label, '01/11/2026 a 30/11/2026');
    vm.dispose();
  });

  test('regiões: bairro com clientes e faturamento; retirada à parte; mapa por centro do bairro', () async {
    final vm = AdminRegionsViewModel(
      server: DefaultAdminRegionsServer(monitoring: monitoring),
      coordinator: coordinator,
      period: const DashboardPeriod(DashboardPeriodKind.month),
    );
    await vm.load();
    final names = vm.districtList!.entries.map((e) => e.title).toList();
    expect(names, containsAll(['Plano Diretor Norte', 'Centro (Taquaralto)', 'Plano Diretor Sul']));
    expect(vm.districtList!.entries.first.value, '1 pedido');
    expect(vm.pickUpLine, startsWith('Retirada na loja: '));
    expect(vm.canShowMap, isTrue);
    expect(vm.tileUrl, isNull, reason: 'o simulador usa o mapa simplificado');
    expect(vm.circles.every((c) => (c.intensity - 0.9).abs() < 0.001), isTrue, reason: 'um pedido em cada bairro');
    vm.toggleMap();
    expect((vm.showMap, vm.mapButton.label), (true, 'Esconder o mapa'));
    vm.dispose();
  });

  test('status: serviços com texto, números e erros; sem rede fica o último valor', () async {
    final server = _FlakyStatus(DefaultAdminStatusServer(monitoring: monitoring));
    final vm = AdminStatusViewModel(server: server, coordinator: coordinator, refreshEvery: const Duration(hours: 1));
    await vm.load();
    expect(vm.services.length, 8);
    expect(vm.services.firstWhere((s) => s.label == 'Serviço de CEP').stateText, 'Usando plano B');
    expect(vm.services.firstWhere((s) => s.label == 'Banco de dados').stateText, 'No ar');
    expect(vm.numbers.map((n) => n.$1), contains('Fila de análise humana'));
    expect(vm.updatedLabel, startsWith('Atualizado às '));

    server.fail = const ApiException(statusCode: 0, code: 'network_error', message: 'x');
    await vm.refresh();
    expect((vm.isStale, vm.services.length), (true, 8));
    expect(vm.updatedLabel, contains('sem conexão'));

    server.fail = const ApiException(statusCode: 403, code: 'forbidden', message: 'Acesso negado.');
    await vm.refresh();
    expect(coordinator.events.last, 'access_denied');
    vm.dispose();
  });
}
