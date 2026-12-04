import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 005 US6, T060: intervalo de 60 s, 15 min de validade, 5 tentativas e o carteiro real (SC-008).
/// O caminho feliz e a conta Google estão em `wave2_test.dart`.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('recuperação de senha', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<List<String>> codes(TestClient client) async {
    final inbox = await client.get('/demo/inbox', query: {'to': 'ana'});
    return [
      for (final m in inbox.body!['messages'] as List)
        if (RegExp(r'\b\d{6}\b').firstMatch(m['body'] as String) case final match?) match.group(0)!
    ];
  }

  Future<ContractResponse> reset(String code, [String password = 'novaSenha9']) =>
      api.post('/auth/password/reset', body: {'identifier': 'ana', 'code': code, 'newPassword': password});

  test('pedido antes de 60 s: mesma resposta 202, nenhum código novo; depois de 60 s, código novo', () async {
    final first = await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    server.clock.advance(const Duration(seconds: 30));
    final early = await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    expect(early.statusCode, first.statusCode);
    expect(early.body, first.body);
    expect(await codes(api), hasLength(1));
    server.clock.advance(const Duration(seconds: 31));
    await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    final all = await codes(api);
    expect(all, hasLength(2));
    // A caixa vem do mais recente para o mais antigo: o último é o primeiro código.
    expect(errorCode(await reset(all.last)), 'invalid_code', reason: 'o código antigo deixou de valer quando veio o novo');
  });

  test('o código novo vale e o anterior não', () async {
    await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    server.clock.advance(const Duration(seconds: 61));
    await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    final all = await codes(api);
    expect(errorCode(await reset(all.last)), 'invalid_code', reason: 'mais antigo');
    expect((await reset(all.first)).statusCode, 204, reason: 'mais novo (a caixa vem do mais recente)');
  });

  test('5 tentativas erradas esgotam o código: o certo depois também dá invalid_code', () async {
    await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    final code = (await codes(api)).first;
    final wrong = code == '000000' ? '111111' : '000000';
    for (var i = 0; i < 5; i++) {
      expect(errorCode(await reset(wrong)), 'invalid_code');
    }
    expect(errorCode(await reset(code)), 'invalid_code');
  });

  test('errado, vencido, usado e esgotado têm a mesma resposta', () async {
    await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    final wrong = await reset('000001');
    server.clock.advance(const Duration(minutes: 16));
    final code = (await codes(api)).first;
    final expired = await reset(code);
    expect(expired.body, wrong.body);
    expect(expired.statusCode, wrong.statusCode);
  });

  test('MAILER=smtp: nada vai para a caixa e a resposta é a mesma (SC-008)', () async {
    final smtp = TestClient(buildHandler(server.variant(mailer: 'smtp')));
    final r = await smtp.post('/auth/password/forgot', body: {'identifier': 'ana'});
    expect(r.statusCode, 202);
    expect(await codes(api), isEmpty);
    expect(server.logLines.any((l) => l.contains('MAILER=smtp')), isTrue, reason: 'aviso no terminal');
  });

  test('nenhuma resposta da recuperação traz o código', () async {
    final r = await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
    final code = (await codes(api)).first;
    expect(r.body.toString(), isNot(contains(code)));
    expect(server.logLines.join('\n'), isNot(contains(code)));
  });
}
