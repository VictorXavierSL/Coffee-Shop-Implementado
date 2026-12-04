import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 025 T008: o repositório lê o que o simulador devolve.
void main() {
  late AdminOperationRepository repo;

  setUp(() async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault())
        .login(identifier: 'admin', password: '123456');
    repo = AdminOperationRepository(api: api);
  });

  test('cardápio, cupom travado, taxas com senha e fila', () async {
    final products = await repo.products();
    expect(products, isNotEmpty);
    expect(products.first.sizes.first.cost, greaterThan(0));
    final created = await repo.createProduct({
      'categoryId': 'latte',
      'name': 'Teste',
      'sizes': [
        {'code': 'M', 'price': 10, 'cost': 11},
      ],
    });
    expect((created.status, created.sizes.single.loss), (ProductStatus.active, true));
    final archived = await repo.updateProduct(created.id, {'status': 'archived'});
    expect(archived.status, ProductStatus.archived);

    final cafe10 = (await repo.coupons()).firstWhere((c) => c.code == 'CAFE10');
    expect(cafe10.locked, isTrue);

    final fees = await repo.fees();
    await expectLater(repo.saveFees(fees, password: 'errada00'), throwsA(isA<ApiException>()));
    final saved = await repo.saveFees(fees, password: '123456');
    expect(saved.updatedBy, 'admin');

    expect(await repo.reviews(), isA<List<ReviewQueueItem>>());
  });
}
