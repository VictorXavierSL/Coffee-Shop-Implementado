import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 021-A T023: a barreira de termos depois de publicar uma versão nova, e o reset.
/// O caminho básico (bloqueio, `/me` livre, aceite) está em `wave2_test.dart`.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('barreira de termos', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<ContractResponse> publish() => api.post('/demo/legal/terms/publish',
      body: {'changesSummary': 'Novo prazo de cancelamento.'}, headers: {'X-Demo-Key': TestServer.demoKey});

  test('depois de publicar: rotas autenticadas 403; /me, documentos, aceite e logout liberados', () async {
    final token = await api.login();
    expect((await publish()).statusCode, anyOf(200, 201));
    for (final path in ['/categories', '/products', '/cep/77001002']) {
      expect(errorCode(await api.get(path, token: token)), 'terms_acceptance_required', reason: path);
    }
    expect(errorCode(await api.put('/me/address', token: token, body: {'cep': '77001002'})), 'terms_acceptance_required');
    expect((await api.get('/me', token: token)).statusCode, 200);
    expect((await api.get('/legal')).body!['terms']['version'], '1.1');
    expect((await api.get('/legal/terms')).statusCode, 200);
    expect((await api.post('/auth/logout', token: token)).statusCode, 204, reason: 'sair nunca fica preso');
  });

  test('depois do aceite da versão nova → 200', () async {
    final token = await api.login();
    await publish();
    final accepted = await api.post('/me/legal-acceptance',
        token: token, body: {'termsVersion': '1.1', 'privacyVersion': '1.0'});
    expect(accepted.statusCode, 200);
    expect((await api.get('/categories', token: token)).statusCode, 200);
  });

  test('conta nova cadastrada com a versão vigente não é barrada', () async {
    await publish();
    final r = await api.post('/auth/register', body: {
      'name': 'Joana Prado',
      'username': 'joana',
      'email': 'joana@coffee.dev',
      'password': 'cafe1234',
      'acceptedTerms': {'termsVersion': '1.1', 'privacyVersion': '1.0'},
    });
    expect(r.statusCode, 201);
    expect((await api.get('/categories', token: r.body!['token'] as String)).statusCode, 200);
  });

  test('reset volta à 1.0 com as contas de demonstração aceitas', () async {
    await publish();
    await server.reset();
    expect((await api.get('/legal')).body!['terms']['version'], '1.0');
    for (final identifier in [SeedBase.demoEmail, SeedBase.noAddressEmail]) {
      final token = await api.login(identifier);
      expect((await api.get('/me', token: token)).body!['termsAccepted'], isTrue, reason: identifier);
      expect((await api.get('/categories', token: token)).statusCode, 200, reason: identifier);
    }
  });
}
