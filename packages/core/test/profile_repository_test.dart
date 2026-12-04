import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 010: repositório do perfil contra o simulador (mesmas regras do servidor).
void main() {
  late AuthorizedApiClient api;
  setUp(() async {
    final session = InMemorySessionStore();
    api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
  });

  test('edita nome e usuário; usuário em uso vira username_taken', () async {
    final repo = ProfileRepository(api: api);
    final user = await repo.update(name: 'Ana Nova', username: 'ana.nova');
    expect((user.name, user.username, user.hasPassword), ('Ana Nova', 'ana.nova', true));
    await expectLater(repo.update(username: 'davi'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'username_taken')));
  });

  test('senha atual errada → validation_error; certa troca', () async {
    final repo = ProfileRepository(api: api);
    await expectLater(repo.changePassword(currentPassword: 'errada', newPassword: 'novaSenha9'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'validation_error')));
    await repo.changePassword(currentPassword: '123456', newPassword: 'novaSenha9');
  });

  test('histórico: pedido novo aparece primeiro, com resumo e total', () async {
    await CartRepository(api: api).add('p_flat_white');
    final order = await OrderRepository(api: api).checkout(
        deliveryType: DeliveryType.pickUp, paymentMethod: PaymentMethod.pix, idempotencyKey: OrderRepository.newIdempotencyKey());
    final page = await ProfileRepository(api: api).history();
    expect(page.items.first.id, order.id);
    expect(page.items.first.itemsSummary, startsWith('Flat White'));
    expect(page.items.first.total, order.summary.total);
  });
}
