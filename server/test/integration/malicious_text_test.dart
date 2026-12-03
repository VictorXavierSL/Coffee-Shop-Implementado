import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 005 T068: os textos maliciosos de R10 em todos os campos da 005. Nenhum vira 500, nenhum
/// vaza SQL ou pilha, nenhum é devolvido na mensagem de erro. Entra na esteira da 009.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('textos maliciosos (005)', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final handler = buildHandler(server.ctx);
  final leak = RegExp(r'(select\s|insert\s|\bfrom\s|stack|exception|\.dart|postgres|sqlstate)', caseSensitive: false);

  const terms = {'termsVersion': '1.0', 'privacyVersion': '1.0'};
  final register = {'name': 'Joana Prado', 'username': 'joana', 'email': 'joana@coffee.dev', 'password': 'cafe1234', 'acceptedTerms': terms};

  /// Rota, corpo válido e os campos que recebem o texto.
  final routes = <(String, Map<String, Object>, List<String>)>[
    ('/auth/login', {'identifier': 'ana', 'password': '123456'}, ['identifier', 'password']),
    ('/auth/register', register, ['name', 'username', 'email', 'password']),
    ('/auth/external', {'provider': 'google', 'grant': 'demo-google'}, ['provider', 'grant']),
    ('/auth/remembered', {'rememberToken': 'x'}, ['rememberToken']),
    ('/auth/resume', {'rememberToken': 'x'}, ['rememberToken']),
    ('/auth/password/forgot', {'identifier': 'ana'}, ['identifier']),
    ('/auth/password/reset', {'identifier': 'ana', 'code': '123456', 'newPassword': 'novaSenha9'}, ['identifier', 'code', 'newPassword']),
  ];

  var ip = 0;
  for (final (path, valid, fields) in routes) {
    for (final field in fields) {
      test('$path → $field', () async {
        for (final (i, text) in maliciousTexts.indexed) {
          // Um IP por tentativa: o limite por IP não esconde o tratamento do campo.
          final api = TestClient(handler, ip: '10.9.${ip ~/ 250}.${ip++ % 250 + 1}');
          final r = await api.post(path, body: {...valid, field: text});
          final where = '$field, texto ${i + 1}';
          expect(r.statusCode, lessThan(500), reason: where);
          final message = r.body?['error']?['message'] as String? ?? '';
          expect(leak.hasMatch(message), isFalse, reason: '$where: $message');
          if (text.length > 1) expect(message, isNot(contains(text)), reason: '$where: texto devolvido');
        }
        expect(server.logLines.where((l) => l.contains('<script>')), isEmpty, reason: 'log sem o texto cru');
      });
    }
  }

  test('a tabela de contas continua inteira depois da bateria', () async {
    final api = TestClient(handler, ip: '10.8.0.1');
    for (final text in maliciousTexts) {
      await api.post('/auth/login', body: {'identifier': text, 'password': text});
    }
    expect((await api.post('/auth/login', body: {'identifier': 'ana', 'password': SeedBase.demoPassword})).statusCode, 200);
  });
}
