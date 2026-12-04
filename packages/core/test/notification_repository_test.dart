import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 020: repositório contra o simulador (mesmas regras do servidor).
void main() {
  test('pedido aprovado gera aviso; since, lida e todas lidas', () async {
    final session = InMemorySessionStore();
    final mock = MockApiClient(latency: Duration.zero, demoMode: true);
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
    final repo = NotificationRepository(api: api);
    await repo.markAllRead();
    final last = (await repo.page()).items.firstOrNull?.id;
    expect(await repo.unreadCount(), 0);

    await CartRepository(api: api).add('p_flat_white');
    final orders = OrderRepository(api: api);
    final order = await orders.checkout(
        deliveryType: DeliveryType.pickUp, paymentMethod: PaymentMethod.pix, idempotencyKey: OrderRepository.newIdempotencyKey());
    await (await AdminRepository.signInDemo(mock)).settlePix(order.id);

    final fresh = await repo.since(last);
    expect(fresh.map((n) => n.type), containsAll(['order_confirmed', 'invoice_issued']));
    expect(fresh.every((n) => n.orderId == order.id), isTrue);
    expect(await repo.unreadCount(), fresh.length);
    await repo.markRead(fresh.first.id);
    expect(await repo.unreadCount(), fresh.length - 1);
    await repo.markAllRead();
    expect(await repo.unreadCount(), 0);
  });
}
