import 'package:coffee_shop/app/admin_scene.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/location/location_source.dart';
import 'package:coffee_shop/app/location/navigation_launcher.dart';
import 'package:coffee_shop/app/pending_marks.dart';
import 'package:coffee_shop/scenes/admin_order_detail/admin_order_detail_coordinator.dart';
import 'package:coffee_shop/scenes/admin_order_detail/admin_order_detail_server.dart';
import 'package:coffee_shop/scenes/admin_order_detail/admin_order_detail_view_model.dart';
import 'package:coffee_shop/scenes/courier_delivery/courier_delivery_coordinator.dart';
import 'package:coffee_shop/scenes/courier_delivery/courier_delivery_view_model.dart';
import 'package:coffee_shop/scenes/courier_home/courier_home_coordinator.dart';
import 'package:coffee_shop/scenes/courier_home/courier_home_server.dart';
import 'package:coffee_shop/scenes/courier_home/courier_home_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Location implements LocationSource {
  _Location({this.access = LocationAccess.granted, this.simulated = false});
  LocationAccess access;
  @override
  final bool simulated;
  int asked = 0;

  @override
  Future<LocationAccess> ensureAccess() async {
    asked++;
    return access;
  }

  @override
  Future<LocationFix?> current() async =>
      access == LocationAccess.granted ? (lat: -10.1850, lng: -48.3330, at: DateTime.now().toUtc()) : null;
}

class _Navigation implements NavigationLauncher {
  final opened = <(double, double)>[];
  @override
  Future<bool> open(double lat, double lng) async {
    opened.add((lat, lng));
    return true;
  }
}

/// Servidor que pode "perder a rede" nas marcações e na posição.
class _Flaky implements CourierHomeServer {
  _Flaky(this.inner);
  final CourierHomeServer inner;
  bool offline = false;
  int positions = 0;
  static const _down = ApiException(statusCode: 0, code: 'network_error', message: 'x');

  @override
  Future<(List<CourierAvailable>, List<CourierDelivery>)> load() => inner.load();
  @override
  Future<List<CourierDelivery>> deliveries() => inner.deliveries();
  @override
  Future<CourierDelivery> take(String orderId) => inner.take(orderId);
  @override
  Future<void> giveBack(String orderId) => inner.giveBack(orderId);
  @override
  Future<List<CourierDelivery>> startTrip() => inner.startTrip();
  @override
  Future<void> sendPosition(double lat, double lng, DateTime at) async {
    if (offline) throw _down;
    positions++;
    await inner.sendPosition(lat, lng, at);
  }

  @override
  Future<CourierDelivery> mark(String orderId, {required String markId, required CourierMarkKind kind, required DateTime at}) async {
    if (offline) throw _down;
    return inner.mark(orderId, markId: markId, kind: kind, at: at);
  }

  @override
  Future<void> logout() => inner.logout();
}

class _Coordinator implements CourierHomeCoordinator, CourierDeliveryCoordinator, AdminOrderDetailCoordinator {
  final events = <String>[];
  String? outcome;
  bool confirmAnswer = true;
  String? courier;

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
  Future<bool> confirm({required String title, required String message, required String confirmLabel}) async {
    events.add('confirm:$title');
    return confirmAnswer;
  }

  @override
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel = 'Salvar'}) async =>
      null;
  @override
  Future<void> openDelivery(String orderId) async => events.add('open:$orderId');
  @override
  Future<void> openChat(String orderId) async => events.add('chat:$orderId');
  @override
  void loggedOut() => events.add('logged_out');
  @override
  Future<String?> chooseOutcome(OutcomeSheetViewModel Function(void Function(String) pick) build) async {
    String? picked;
    final sheet = build((o) => picked = o);
    if (outcome != null) sheet.options.firstWhere((o) => o.label == outcome).onSelected();
    return picked;
  }

  @override
  Future<String?> chooseCourier(List<(String, String)> options) async => courier ?? options.first.$1;

  String get lastMessage => events.lastWhere((e) => e.startsWith('message:'), orElse: () => '').replaceFirst('message:', '');
}

/// 028 T014: painel e entrega do entregador e a designação pelo ADM, contra o simulador.
void main() {
  late MockApiClient mock;
  late _Flaky server;
  late _Coordinator coordinator;
  late PendingMarks pending;

  Future<AuthorizedApiClient> signIn(String identifier) async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault()).login(identifier: identifier, password: '123456');
    return api;
  }

  setUp(() async {
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    final api = await signIn('entregador');
    server = _Flaky(DefaultCourierHomeServer(courier: CourierRepository(api: api), auth: AuthRepository(api: api, sessionStore: InMemorySessionStore(), vault: MemoryRememberVault())));
    coordinator = _Coordinator();
    pending = PendingMarks();
  });
  tearDown(InterScreenEnvironment.reset);

  CourierHomeViewModel home(_Location location) => CourierHomeViewModel(
      server: server, coordinator: coordinator, location: location, pending: pending, tick: const Duration(hours: 1));

  CourierDeliveryViewModel delivery(String id, _Location location, _Navigation nav) => CourierDeliveryViewModel(
      orderId: id, server: server, coordinator: coordinator, location: location, navigation: nav, pending: pending);

  test('painel: disponíveis sem nome; pegar, iniciar e pedir o GPS; posição a cada volta; negado avisa', () async {
    final location = _Location(access: LocationAccess.denied);
    final vm = home(location);
    await vm.load();
    expect(vm.availableCards.length, 2);
    expect(vm.availableCards.first.lines.first, contains('km da loja'));
    expect(vm.myCards, isEmpty);
    await vm.take(vm.available.first.orderId);
    expect((vm.mine.length, vm.canStart), (1, true));
    expect(vm.myCards.single.title, startsWith('Pedro'));
    await vm.startTrip();
    expect(vm.hasOnStreet, isTrue);
    expect(location.asked, 1);
    expect(vm.locationNotice, CourierHomeViewModel.deniedText);
    await vm.onTick();
    expect(server.positions, 0, reason: 'sem permissão, nada vai');
    vm.dispose();

    final granted = home(_Location());
    await granted.load();
    await granted.onTick();
    expect(server.positions, 1);
    granted.dispose();
  });

  test('painel: no navegador mostra "Posição simulada" e não pede a localização', () async {
    final location = _Location(access: LocationAccess.simulated, simulated: true);
    final vm = home(location);
    await vm.load();
    expect((vm.simulated, vm.locationNotice), (true, null));
    vm.dispose();
  });

  test('entrega: navegação, Cheguei, ausente com confirmação, Tentar de novo e recebeu fecha a tela', () async {
    final location = _Location();
    final nav = _Navigation();
    final h = home(location);
    await h.load();
    final id = h.available.first.orderId;
    await h.take(id);
    await h.startTrip();
    h.dispose();

    final vm = delivery(id, location, nav);
    await vm.load();
    expect(vm.delivery!.customerFirstName, 'Pedro');
    expect(vm.map, isNotNull);
    expect(vm.actions.map((a) => a.label), ['Abrir no app de navegação', 'Cheguei', 'Chat com o cliente']);
    await vm.openNavigation();
    expect(nav.opened, hasLength(1));
    await vm.arrived();
    expect(vm.delivery!.atDoor, isTrue);

    coordinator.outcome = 'Cliente ausente';
    await vm.chooseOutcome();
    expect(coordinator.events, contains('confirm:Confirmar: Cliente ausente?'));
    expect(vm.delivery!.retryAvailable, isTrue);
    expect(vm.actions.map((a) => a.label), contains('Tentar de novo'));
    await vm.tryAgain();
    expect(vm.delivery!.onTheWay, isTrue);

    await vm.arrived();
    coordinator
      ..outcome = 'Cliente recebeu'
      ..confirmAnswer = false;
    await vm.chooseOutcome();
    expect(vm.delivery!.mark, isNull, reason: '"Voltar" não marca');
    coordinator.confirmAnswer = true;
    await vm.chooseOutcome();
    expect(coordinator.events.last, 'close');
    expect(coordinator.events, contains('message:${CourierDeliveryViewModel.doneText}'));
  });

  test('entrega sem internet: a marcação fica guardada e vai depois, sem marcar duas vezes', () async {
    final location = _Location();
    final h = home(location);
    await h.load();
    final id = h.available.first.orderId;
    await h.take(id);
    await h.startTrip();

    final vm = delivery(id, location, _Navigation());
    await vm.load();
    server.offline = true;
    await vm.arrived();
    expect(coordinator.lastMessage, CourierDeliveryViewModel.savedOffline);
    expect((pending.items.length, vm.pendingHere), (1, true));
    expect(h.offline, isTrue);

    server.offline = false;
    await h.flushPending();
    expect(pending.isEmpty, isTrue);
    await h.refresh();
    expect(h.mine.single.atDoor, isTrue);
    h.dispose();
    vm.dispose();
  });

  test('ADM: designar entregador no detalhe do pedido; o entregador vê "Designada pelo ADM"', () async {
    final adminApi = await signIn('admin');
    final detail = AdminOrderDetailViewModel(
      orderId: 'ord_0962',
      server: DefaultAdminOrderDetailServer(admin: AdminRepository(api: adminApi), people: AdminPeopleRepository(api: adminApi)),
      coordinator: coordinator,
    );
    await detail.load();
    expect((detail.canAssign, detail.assignLabel), (true, 'Designar entregador'));
    await detail.assignCourier();
    expect(coordinator.lastMessage, AdminOrderDetailViewModel.assigned);
    expect(detail.assignLabel, 'Redesignar entregador');
    expect(detail.deliveryRows.map((r) => r.value), contains('Carlos Lima (designada pelo ADM)'));
    detail.dispose();

    final h = home(_Location());
    await h.load();
    expect(h.myCards.single.badges, contains('Designada pelo ADM'));
    h.dispose();
  });
}
