import 'package:coffee_shop/scenes/notifications/notifications_coordinator.dart';
import 'package:coffee_shop/scenes/notifications/notifications_server.dart';
import 'package:coffee_shop/scenes/notifications/notifications_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements NotificationsCoordinator {
  final events = <String>[];

  @override
  Future<void> open(AppNotification n) async => events.add('open:${n.screen.apiValue}:${n.orderId}');

  @override
  void close() => events.add('close');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

/// 020 T014: contra o simulador (mesmas regras do servidor).
void main() {
  late MockApiClient mock;
  late NotificationRepository repo;
  late _Coordinator coordinator;
  late OrderRepository orders;

  setUp(() async {
    final session = InMemorySessionStore();
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
    repo = NotificationRepository(api: api);
    orders = OrderRepository(api: api);
    coordinator = _Coordinator();
    await CartRepository(api: api).add('p_flat_white');
    final order = await orders.checkout(
        deliveryType: DeliveryType.pickUp, paymentMethod: PaymentMethod.pix, idempotencyKey: OrderRepository.newIdempotencyKey());
    // 024: as operações de demonstração são do ADM.
    final admin = await AdminRepository.signInDemo(mock);
    await admin.settlePix(order.id);
    for (var i = 0; i < 3; i++) {
      await admin.advance(order.id);
    }
  });

  NotificationsViewModel make({void Function()? onRead}) => NotificationsViewModel(
        server: DefaultNotificationsServer(repository: repo),
        coordinator: coordinator,
        onReadChanged: onRead,
        clock: () => DateTime.now().add(const Duration(minutes: 5)),
      );

  test('lista mais nova primeiro, não lidas destacadas e "há 5 min"', () async {
    final vm = make();
    await vm.load();
    expect(vm.items.first.type, 'rate_order');
    expect(vm.tiles.first.unread, isTrue);
    expect(vm.tiles.first.timeLabel, 'há 5 min');
    expect(vm.contentState, isNull);
    vm.dispose();
  });

  test('tocar marca como lida e abre o assunto; "Marcar todas" zera', () async {
    var reads = 0;
    final vm = make(onRead: () => reads++);
    await vm.load();
    final rate = vm.items.first;
    await vm.open(rate);
    await Future<void>.delayed(Duration.zero);
    expect(coordinator.events.last, 'open:order_rating:${rate.orderId}');
    expect(vm.items.first.read, isTrue);
    await vm.markAllRead();
    expect((vm.hasUnread, await repo.unreadCount()), (false, 0));
    expect(reads, greaterThanOrEqualTo(2));
    vm.dispose();
  });

  test('sem notificações: "Nenhuma notificação por enquanto."', () async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'davi', password: '123456');
    final vm = NotificationsViewModel(
        server: DefaultNotificationsServer(repository: NotificationRepository(api: api)), coordinator: coordinator);
    await vm.load();
    expect(vm.contentState?.title, NotificationsViewModel.empty);
    vm.dispose();
  });
}
