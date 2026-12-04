import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 014-A T009: o que falta no `wave2_test.dart` sobre o endereço.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('endereço', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));
  final cep = server.ctx.cepProvider as SimulatedCepProvider;
  setUp(() => cep.offline = false);

  Map<String, dynamic> address() =>
      {'cep': '77001-002', 'street': 'Praça Girassóis', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '10'};

  test('PUT ignora cidade e UF mandadas pelo app (vêm do CEP)', () async {
    final token = await api.login(SeedBase.noAddressEmail);
    final saved = await api.put('/me/address', token: token, body: address()..['city'] = 'São Paulo'..['state'] = 'SP');
    expect(saved.statusCode, 200);
    expect((saved.body!['city'], saved.body!['state']), ('Palmas', 'TO'));
    final me = await api.get('/me', token: token);
    expect(me.body!['hasAddress'], isTrue);
  });

  test('segunda consulta do mesmo CEP vem do cache, sem chamar o serviço de novo', () async {
    final token = await api.login(SeedBase.noAddressEmail);
    final before = cep.calls;
    await api.get('/cep/77001002', token: token);
    final second = await api.get('/cep/77001-002', token: token);
    expect(second.body!['source'], 'cache');
    expect(cep.calls - before, 1);
  });

  test('serviço fora do ar nunca responde 503 nem 5xx (plano B)', () async {
    final token = await api.login(SeedBase.noAddressEmail);
    cep.offline = true;
    for (final code in ['77001002', '77250000', '01001000', '77060000']) {
      final r = await api.get('/cep/$code', token: token);
      expect(r.statusCode, lessThan(500), reason: code);
    }
    final saved = await api.put('/me/address', token: token, body: address());
    expect(saved.statusCode, 200, reason: 'salvar também funciona pelo plano B');
  });
}
