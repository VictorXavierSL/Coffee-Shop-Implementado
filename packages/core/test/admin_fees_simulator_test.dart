import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 025 T014: as taxas salvas pelo ADM valem no simulador como no servidor (carrinho e política de
/// cancelamento). Foto do produto (T010).
void main() {
  late MockApiClient server;

  Future<ApiClient> sessionOf(String identifier) async {
    final store = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: server, sessionStore: store);
    await AuthRepository(api: api, sessionStore: store, vault: MemoryRememberVault()).login(identifier: identifier, password: '123456');
    return api;
  }

  setUp(() => server = MockApiClient(latency: Duration.zero, demoMode: true));

  test('taxas novas valem para o carrinho e para a política de cancelamento', () async {
    final admin = AdminOperationRepository(api: await sessionOf('admin'));
    final ana = await sessionOf('ana@coffee.dev');
    final cart = CartRepository(api: ana);
    await cart.add('p_caffe_mocha');

    final before = await cart.get();
    expect(before.cancellationFeePercent, 10);

    await admin.saveFees(
      const Fees(deliveryBase: 7, deliveryBaseKm: 3, deliveryPerKm: 0, deliveryMax: 7, cancellationPercent: 15),
      password: '123456',
    );

    final after = await cart.get();
    expect(after.cancellationFeePercent, 15);
    expect(after.summary.deliveryFee, 7);
    expect(Formatters.percent(after.cancellationFeePercent), '15');

    final policy = await ana.get('/legal/cancellation');
    expect(policy!['body'] as String, contains('ficam retidos 15%'));
  });

  test('Formatters.percent tira o ".0" e usa vírgula', () {
    expect(Formatters.percent(10), '10');
    expect(Formatters.percent(15.0), '15');
    expect(Formatters.percent(12.5), '12,5');
  });

  test('foto do produto: JPG aceito e servido; arquivo que não é imagem recusado', () async {
    final admin = AdminOperationRepository(api: await sessionOf('admin'));
    final id = (await admin.products()).first.id;
    const jpg = [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3];
    final url = await admin.uploadImage(id, jpg, contentType: 'image/jpeg');
    expect(url, startsWith('/v1/product-images/'));
    expect((await admin.product(id)).imageUrl, url);

    final served = await server.send(ApiRequest(method: HttpMethod.get, path: url.replaceFirst('/v1', '')));
    expect(served.statusCode, 200);
    expect(served.bytes, jpg);

    await expectLater(
      admin.uploadImage(id, 'MZ executável'.codeUnits, contentType: 'image/png'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 415)),
    );
  });
}
