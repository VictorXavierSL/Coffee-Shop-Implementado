import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uso do simulador pelos repositórios (contrato 1.0.0). A conferência rota a rota contra o
/// `openapi.yaml` fica em `test/contract/`.
void main() {
  late InMemorySessionStore session;
  late ApiClient api;
  late AuthRepository auth;

  late MockApiClient mock;

  setUp(() {
    session = InMemorySessionStore();
    mock = MockApiClient(latency: Duration.zero, demoMode: true);
    api = AuthorizedApiClient(
      inner: mock,
      sessionStore: session,
    );
    auth = AuthRepository(api: api, sessionStore: session);
  });

  test('POST /auth/login com credenciais válidas salva a sessão com validade', () async {
    final s = await auth.login(identifier: MockDatabase.demoEmail, password: MockDatabase.demoPassword);
    expect(s.token, isNotEmpty);
    expect(s.user.name, 'Ana Souza');
    expect(s.user.username, 'ana');
    expect(s.user.role, UserRole.cliente);
    expect(s.expiresAt, isNotNull);
    expect(session.hasSession, isTrue);
  });

  test('POST /auth/login com senha errada → 401 invalid_credentials', () async {
    expect(
      () => auth.login(identifier: MockDatabase.demoEmail, password: 'errada'),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'status', 401)
          .having((e) => e.code, 'code', 'invalid_credentials')),
    );
  });

  test('rota protegida sem token → 401 unauthorized', () async {
    expect(
      () => CatalogRepository(api: api).products(),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'unauthorized')),
    );
  });

  test('erro de validação traz details.fields', () async {
    await expectLater(
      () => auth.login(identifier: 'sem@ponto', password: '123456'),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'validation_error')
          .having((e) => (e.details!['fields'] as List).first['field'], 'field', 'identifier')),
    );
  });

  group('autenticado', () {
    setUp(() => auth.login(identifier: MockDatabase.demoEmail, password: MockDatabase.demoPassword));

    test('GET /products filtra por categoria e busca', () async {
      final catalog = CatalogRepository(api: api);
      final lattes = await catalog.products(categoryId: 'latte');
      expect(lattes.every((p) => p.categoryId == 'latte'), isTrue);

      final mocha = await catalog.products(query: 'mocha');
      expect(mocha.map((p) => p.name), containsAll(['Caffe Mocha', 'Mocha Fusi']));
    });

    test('GET /products/{id} inexistente → 404', () async {
      expect(
        () => CatalogRepository(api: api).product('nao_existe'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
      );
    });

    test('POST /orders/quote em R\$: 14,90 + 5,00 de entrega = 19,90', () async {
      final mocha = await CatalogRepository(api: api).product('p_caffe_mocha');
      final summary = await OrderRepository(api: api).quote(
        deliveryType: DeliveryType.deliver,
        items: [CartItem(product: mocha, sizeCode: 'M', quantity: 1)],
      );
      expect(summary.subtotal, 14.90);
      expect(summary.deliveryFeeOriginal, 7.0);
      expect(summary.deliveryFee, 5.0);
      expect(summary.total, 19.90);
      expect(Formatters.money(summary.total), 'R\$ 19,90');
    });

    test('POST /orders com Pix; GET não avança; o avanço de demonstração (ADM) avança', () async {
      final mocha = await CatalogRepository(api: api).product('p_caffe_mocha');
      final orders = OrderRepository(api: api);
      final created = await orders.place(
        deliveryType: DeliveryType.deliver,
        items: [CartItem(product: mocha, sizeCode: 'L', quantity: 2)],
        paymentMethod: PaymentMethod.pix,
        idempotencyKey: OrderRepository.newIdempotencyKey(),
        address: const Address(title: 'Casa', line: 'Quadra 104 Norte, Palmas-TO'),
      );
      expect(created.status, OrderStatus.placed);
      expect(created.paymentMethod, PaymentMethod.pix);
      expect(created.summary.subtotal, closeTo(17.90 * 2, 0.001));

      expect((await orders.order(created.id)).status, OrderStatus.placed);
      expect((await orders.order(created.id)).status, OrderStatus.placed);
      // 024: o cliente não chama mais /demo/*; o ADM sim.
      await expectLater(api.post('/demo/orders/${created.id}/advance'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'forbidden')));
      expect((await (await AdminRepository.signInDemo(mock)).advance(created.id)).status, OrderStatus.preparing);
    });

    test('a mesma chave repetida devolve o mesmo pedido', () async {
      final mocha = await CatalogRepository(api: api).product('p_caffe_mocha');
      final orders = OrderRepository(api: api);
      final key = OrderRepository.newIdempotencyKey();
      Future<Order> place() => orders.place(
            deliveryType: DeliveryType.pickUp,
            items: [CartItem(product: mocha, sizeCode: 'S', quantity: 1)],
            paymentMethod: PaymentMethod.credit,
            idempotencyKey: key,
          );
      expect((await place()).id, (await place()).id);
    });

    test('POST /auth/logout invalida o token', () async {
      await auth.logout();
      expect(session.hasSession, isFalse);
    });
  });

  test('Formatters.money usa R\$ com vírgula e milhar', () {
    expect(Formatters.money(14.9), 'R\$ 14,90');
    expect(Formatters.money(0), 'R\$ 0,00');
    expect(Formatters.money(1234.5), 'R\$ 1.234,50');
  });
}
