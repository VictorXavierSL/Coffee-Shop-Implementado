import 'package:coffee_shop/app/inter_screens/error_catalog.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/post_login_router.dart';
import 'package:coffee_shop/scenes/admin_audit/admin_audit_coordinator.dart';
import 'package:coffee_shop/scenes/admin_audit/admin_audit_server.dart';
import 'package:coffee_shop/scenes/admin_audit/admin_audit_view_model.dart';
import 'package:coffee_shop/scenes/admin_demo/admin_demo_coordinator.dart';
import 'package:coffee_shop/scenes/admin_demo/admin_demo_server.dart';
import 'package:coffee_shop/scenes/admin_demo/admin_demo_view_model.dart';
import 'package:coffee_shop/scenes/admin_home/admin_home_coordinator.dart';
import 'package:coffee_shop/scenes/admin_home/admin_home_server.dart';
import 'package:coffee_shop/scenes/admin_home/admin_home_view_model.dart';
import 'package:coffee_shop/scenes/admin_order_detail/admin_order_detail_coordinator.dart';
import 'package:coffee_shop/scenes/admin_order_detail/admin_order_detail_server.dart';
import 'package:coffee_shop/scenes/admin_order_detail/admin_order_detail_view_model.dart';
import 'package:coffee_shop/scenes/admin_orders/admin_orders_coordinator.dart';
import 'package:coffee_shop/scenes/admin_orders/admin_orders_server.dart';
import 'package:coffee_shop/scenes/admin_orders/admin_orders_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

/// Coordenador único para as cenas do painel: anota o que a cena pediu.
class _Coordinator
    implements
        AdminHomeCoordinator,
        AdminOrdersCoordinator,
        AdminOrderDetailCoordinator,
        AdminAuditCoordinator,
        AdminDemoCoordinator {
  final events = <String>[];
  bool resetAnswer = true;

  @override
  void openOrders(AdminOrderFilter filter) => events.add('orders:${filter.apiValue}');
  @override
  void openAudit() => events.add('audit');
  @override
  void openDemo() => events.add('demo');
  @override
  void openMenu() => events.add('menu');
  @override
  void openPromotions() => events.add('promotions');
  @override
  void openFees() => events.add('fees');
  @override
  void openReviews() => events.add('reviews');
  @override
  void openUsers({bool couriers = false}) => events.add(couriers ? 'couriers' : 'users');
  @override
  void openRatings() => events.add('ratings');
  @override
  void openDashboard() => events.add('dashboard');
  String? courierChoice;
  @override
  Future<String?> chooseCourier(List<(String, String)> options) async => courierChoice;
  @override
  void openStatus() => events.add('status');
  @override
  void openChats() => events.add('chats');
  @override
  void openOrder(String id) => events.add('order:$id');
  @override
  void loggedOut() => events.add('logged_out');
  @override
  void accessDenied() => events.add('access_denied');
  @override
  void sessionExpired() => events.add('session_expired');
  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  Future<bool> confirmReset() async => resetAnswer;
  @override
  void afterReset() => events.add('after_reset');
}

/// Servidor do início que pode falhar na atualização automática.
class _FlakyHomeServer implements AdminHomeServer {
  _FlakyHomeServer(this.inner);
  final AdminHomeServer inner;
  ApiException? fail;

  @override
  Future<AdminDashboard> dashboard() async {
    if (fail case final e?) throw e;
    return inner.dashboard();
  }

  @override
  Future<AdminDemoInfo> demoInfo() => inner.demoInfo();

  @override
  Future<void> logout() => inner.logout();
}

/// 024 T015: cenas do Painel de ADM contra o simulador (mesmas regras do servidor).
void main() {
  late MockApiClient mock;
  late InMemorySessionStore session;
  late AuthRepository auth;
  late AdminRepository admin;
  late AdminPeopleRepository people;
  late _Coordinator coordinator;
  late User adminUser;

  setUp(() async {
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    auth = AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault());
    adminUser = (await auth.login(identifier: 'admin', password: '123456')).user;
    admin = AdminRepository(api: api);
    people = AdminPeopleRepository(api: api);
    coordinator = _Coordinator();
  });
  tearDown(InterScreenEnvironment.reset);

  test('ADM vai ao painel, sem o passo do endereço; o cliente segue igual', () {
    expect(adminUser.role, UserRole.adm);
    expect(PostLoginRouter.stepsFor(adminUser), [LoginStep.adminHome]);
  });

  test('catálogo: "só com senha" com e sem código enviado; acesso negado', () {
    String title(String code, [Json? details]) =>
        ErrorCatalog.resolve(ApiException(statusCode: 403, code: code, message: 'x', details: details)).title;
    expect(title('staff_password_only'), 'Contas ADM entram só com senha.');
    expect(title('staff_password_only', {'role': 'adm', 'codeSent': true}),
        'Contas ADM entram só com senha. Enviamos um código para você criar a sua.');
    expect(title('forbidden'), 'Acesso negado.');
  });

  test('início: quatro índices, "Atualizado às", menu com Demonstração; sem rede fica o último valor', () async {
    final server = _FlakyHomeServer(DefaultAdminHomeServer(admin: admin, auth: auth));
    final vm = AdminHomeViewModel(server: server, coordinator: coordinator, refreshEvery: const Duration(hours: 1));
    await vm.load();
    expect(vm.stats.map((s) => s.label), ['Vendas do dia', 'Pedidos do dia', 'Pedidos em aberto', 'Análises humanas']);
    expect(vm.updatedLabel, startsWith('Atualizado às '));
    expect(vm.menu.map((m) => m.title),
        ['Dashboard', 'Pedidos', 'Revisões', 'Cardápio', 'Promoções e cupons', 'Taxas', 'Usuários', 'Entregadores',
          'Avaliações', 'Chats', 'Status do servidor', 'Registro de ações', 'Demonstração']);
    vm.stats[3].onTap!();
    expect(coordinator.events.last, 'reviews');
    vm.stats[0].onTap!(); // 027: "Vendas do dia" abre o dashboard no Hoje
    expect(coordinator.events.last, 'dashboard');

    final before = vm.dashboard;
    server.fail = const ApiException(statusCode: 0, code: 'network_error', message: 'x');
    await vm.refresh();
    expect((vm.isStale, identical(vm.dashboard, before)), (true, true));
    expect(vm.updatedLabel, endsWith('sem conexão'));

    vm.stats[2].onTap!();
    expect(coordinator.events.last, 'orders:open');
    vm.dispose();
  });

  test('sessão de cliente no painel: acesso negado volta ao login', () async {
    await auth.logout();
    await auth.login(identifier: 'ana@coffee.dev', password: '123456');
    final vm = AdminHomeViewModel(server: DefaultAdminHomeServer(admin: admin, auth: auth), coordinator: coordinator);
    await vm.load();
    await vm.refresh();
    expect(coordinator.events, contains('access_denied'));
    vm.dispose();
  });

  test('pedidos do dia → detalhe só de leitura com cliente e histórico de etapas', () async {
    final vm = AdminOrdersViewModel(server: DefaultAdminOrdersServer(admin: admin), coordinator: coordinator);
    await vm.load();
    expect(vm.tiles, isNotEmpty);
    vm.tiles.first.onTap!();
    final id = coordinator.events.last.replaceFirst('order:', '');

    await vm.selectFilter(AdminOrderFilter.all);
    await vm.selectStatus(OrderStatus.cancelled);
    expect(vm.orders.every((o) => o.status == OrderStatus.cancelled), isTrue);
    vm.dispose();

    final detail = AdminOrderDetailViewModel(
        orderId: id, server: DefaultAdminOrderDetailServer(admin: admin, people: people), coordinator: coordinator);
    await detail.load();
    expect(detail.headerRows.first.label, 'Cliente');
    expect(detail.itemRows, isNotEmpty);
    expect(detail.paymentRows.map((r) => r.value), isNot(contains(contains('••••'))));
    detail.dispose();
  });

  test('demonstração: avançar o pedido vai para o registro; forçar inter tela e voltar à aba', () async {
    final demo = AdminDemoViewModel(server: DefaultAdminDemoServer(admin: admin, auth: auth), coordinator: coordinator);
    await demo.load();
    final picked = demo.selected!;
    final advance = demo.orderOperations.firstWhere((o) => o.label == 'Avançar etapa');
    await demo.run(advance);
    expect(coordinator.events.last, 'message:Etapa avançada.');

    // Forçar inter tela (dono, 2026-12-04): vai para todos os clientes e entregadores, nunca para o ADM.
    await demo.force('no_internet', 'Sem internet');
    expect(coordinator.events.last, 'message:"Sem internet" enviada a todos os clientes e entregadores.');
    expect(demo.interScreen, isNull);
    final own = await NotificationRepository(api: AuthorizedApiClient(inner: mock, sessionStore: session)).unreadSummary();
    expect(own.demoInterScreen, isNull);
    final clientSession = InMemorySessionStore();
    final clientApi = AuthorizedApiClient(inner: mock, sessionStore: clientSession);
    await AuthRepository(api: clientApi, sessionStore: clientSession, vault: MemoryRememberVault())
        .login(identifier: 'ana', password: '123456');
    final clientNotifications = NotificationRepository(api: clientApi);
    expect((await clientNotifications.unreadSummary()).demoInterScreen, 'no_internet');
    expect((await clientNotifications.unreadSummary()).demoInterScreen, isNull);
    demo.dispose();

    final audit = AdminAuditViewModel(server: DefaultAdminAuditServer(admin: admin, session: session), coordinator: coordinator);
    await audit.load();
    expect(audit.tiles.first.actionLabel, 'Forçou uma inter tela para todos');
    final first = audit.tiles[1];
    expect((first.actionLabel, first.adminLabel), ('Avançou a etapa do pedido', '@admin'));
    expect(audit.entries[1].targetId, picked.id);

    await audit.selectType('product');
    expect(audit.entries, isEmpty);
    audit.dispose();
  });

  test('restaurar os dados pede confirmação e volta ao login', () async {
    final demo = AdminDemoViewModel(server: DefaultAdminDemoServer(admin: admin, auth: auth), coordinator: coordinator);
    coordinator.resetAnswer = false;
    await demo.reset();
    expect(coordinator.events, isEmpty);
    coordinator.resetAnswer = true;
    await demo.reset();
    expect(coordinator.events.last, 'after_reset');
    expect(session.hasSession, isFalse);
    demo.dispose();
  });
}
