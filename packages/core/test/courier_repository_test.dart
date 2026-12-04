import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 028 T007: o repositório do entregador lê o que o simulador devolve.
void main() {
  test('disponíveis, pegar, sair, chegar e recebeu; histórico só com data, bairro e resultado', () async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault())
        .login(identifier: 'entregador', password: '123456');
    final repo = CourierRepository(api: api);

    final available = await repo.available();
    expect(available.map((a) => a.district), containsAll(['Centro (Taquaralto)', 'Plano Diretor Sul']));
    final taken = await repo.take(available.first.orderId);
    expect((taken.customerFirstName, taken.canReturn), ('Pedro', true));
    final trip = await repo.startTrip();
    expect(trip.single.onTheWay, isTrue);
    await repo.sendPosition(-10.185, -48.333, DateTime.now());
    final arrived = await repo.mark(taken.orderId, markId: '00000000-0000-4000-8000-000000000001', kind: CourierMarkKind.arrived, at: DateTime.now());
    expect(arrived.atDoor, isTrue);
    final received = await repo.mark(taken.orderId, markId: '00000000-0000-4000-8000-000000000002', kind: CourierMarkKind.received, at: DateTime.now());
    expect(received.mark, 'delivered');
    expect(await repo.deliveries(), isEmpty, reason: 'entregue pelo entregador sai de "Minhas entregas"');
    final history = await repo.history();
    expect(history.items.single.result, CourierResult.received);
  });
}
