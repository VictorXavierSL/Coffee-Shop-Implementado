import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// Onda 2 no servidor real: contas (005), termos (021-A) e endereço (014-A).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('onda 2', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final handler = buildHandler(server.ctx);
  final api = TestClient(handler);
  final cep = server.ctx.cepProvider as SimulatedCepProvider;
  setUp(() => cep.offline = false);

  const terms = {'termsVersion': '1.0', 'privacyVersion': '1.0'};
  Map<String, dynamic> registerBody({String username = 'joana', String email = 'joana@coffee.dev', String password = 'cafe1234'}) =>
      {'name': 'Joana Prado', 'username': username, 'email': email, 'password': password, 'acceptedTerms': terms};

  group('login (005 US1)', () {
    test('por usuário ou e-mail; mensagem única para usuário ou senha errados', () async {
      final byUser = await api.post('/auth/login', body: {'identifier': 'ANA', 'password': SeedBase.demoPassword});
      expect(byUser.statusCode, 200);
      expect(byUser.body!['user']['username'], 'ana');
      expect(rememberCookie(byUser), isNotNull, reason: 'web: lembrete no cookie');
      final wrong = await api.post('/auth/login', body: {'identifier': 'ana', 'password': 'errada1'});
      final ghost = await api.post('/auth/login', body: {'identifier': 'fantasma', 'password': 'errada1'});
      expect(wrong.body!['error']['message'], 'Usuário ou senha incorretos.');
      expect(ghost.body!['error']['message'], wrong.body!['error']['message']);
    });

    test('e-mail e usuário da mesma conta somam no bloqueio', () async {
      for (var i = 0; i < 2; i++) {
        await api.post('/auth/login', body: {'identifier': 'ana', 'password': 'errada1'});
        await api.post('/auth/login', body: {'identifier': SeedBase.demoEmail, 'password': 'errada1'});
      }
      final fifth = await api.post('/auth/login', body: {'identifier': 'ana', 'password': 'errada1'});
      expect(errorCode(fifth), 'account_locked');
    });

    test('conta só de Google não entra com senha (mesma resposta)', () async {
      final r = await api.post('/auth/login', body: {'identifier': SeedBase.googleEmail, 'password': '123456'});
      expect(errorCode(r), 'invalid_credentials');
    });

    test('20 falhas do mesmo IP → too_many_attempts, outro IP segue', () async {
      for (var i = 0; i < 20; i++) {
        await api.post('/auth/login', body: {'identifier': 'fantasma$i', 'password': 'errada1'});
      }
      final r = await api.post('/auth/login', body: {'identifier': 'outro', 'password': 'errada1'});
      expect(errorCode(r), 'too_many_attempts');
      final other = TestClient(handler, ip: '10.0.0.9');
      expect((await other.post('/auth/login', body: {'identifier': 'ana', 'password': SeedBase.demoPassword})).statusCode, 200);
    });
  });

  group('cadastro (005 US2)', () {
    test('201 com sessão, aceite e e-mail confirmado (simulado)', () async {
      final r = await api.post('/auth/register', body: registerBody());
      expect(r.statusCode, 201);
      expect(r.body!['emailConfirmation'], 'auto_approved');
      expect(r.body!['user']['termsAccepted'], isTrue);
      expect(r.body!['user']['hasAddress'], isFalse);
      expect(r.body!['user']['provider'], 'password');
    });

    test('senha fraca lista cada regra que falta', () async {
      final r = await api.post('/auth/register', body: registerBody(password: 'abc'));
      expect(r.statusCode, 400);
      final rules = [for (final f in r.body!['error']['details']['fields'] as List) f['rule']];
      expect(rules, containsAll(['min_length', 'digit']));
    });

    test('e-mail e usuário repetidos → 409; termos velhos → 409 terms_outdated', () async {
      expect(errorCode(await api.post('/auth/register', body: registerBody(email: SeedBase.demoEmail))), 'email_taken');
      expect(errorCode(await api.post('/auth/register', body: registerBody(username: 'ANA'))), 'username_taken');
      final old = registerBody()..['acceptedTerms'] = {'termsVersion': '0.9', 'privacyVersion': '1.0'};
      expect(errorCode(await api.post('/auth/register', body: old)), 'terms_outdated');
    });

    test('e-mail com quebra de linha é recusado (injeção de cabeçalho)', () async {
      final r = await api.post('/auth/register', body: registerBody(email: 'x@coffee.dev\r\nBcc: y@z.com'));
      expect(r.statusCode, 400);
    });
  });

  group('Google e Apple (005 US3)', () {
    test('comprovante de demonstração entra na conta da Bia; comprovante falso → 401', () async {
      final r = await api.post('/auth/external', body: {'provider': 'google', 'grant': 'demo-google'});
      expect(r.statusCode, 200);
      expect(r.body!['user']['email'], SeedBase.googleEmail);
      expect(errorCode(await api.post('/auth/external', body: {'provider': 'apple', 'grant': 'demo-google'})),
          'invalid_grant');
    });
  });

  group('conta lembrada (005 US5)', () {
    test('lembrete no corpo: remembered → resume gira; o antigo reutilizado esquece o aparelho', () async {
      final login = await api.post('/auth/login',
          body: {'identifier': 'ana', 'password': SeedBase.demoPassword, 'remember': 'body'});
      final first = login.body!['rememberToken'] as String;
      final card = await api.post('/auth/remembered', body: {'rememberToken': first});
      expect(card.body!['name'], 'Ana Souza');
      expect(card.body!['sessionActive'], isTrue);
      final resumed = await api.post('/auth/resume', body: {'rememberToken': first});
      expect(resumed.statusCode, 200);
      final second = resumed.body!['rememberToken'] as String;
      expect(second, isNot(first));
      // Cópia do lembrete antigo: aparelho esquecido, inclusive o lembrete novo.
      expect(errorCode(await api.post('/auth/remembered', body: {'rememberToken': first})), 'remembered_not_found');
      expect(errorCode(await api.post('/auth/remembered', body: {'rememberToken': second})), 'remembered_not_found');
    });

    test('sessão vencida → resume 401 session_expired; o cartão continua', () async {
      final login = await api.post('/auth/login',
          body: {'identifier': 'ana', 'password': SeedBase.demoPassword, 'remember': 'body'});
      final token = login.body!['rememberToken'] as String;
      server.clock.advance(const Duration(hours: 25));
      expect((await api.post('/auth/remembered', body: {'rememberToken': token})).body!['sessionActive'], isFalse);
      expect(errorCode(await api.post('/auth/resume', body: {'rememberToken': token})), 'session_expired');
    });

    test('logout esquece o aparelho', () async {
      final login = await api.post('/auth/login',
          body: {'identifier': 'ana', 'password': SeedBase.demoPassword, 'remember': 'body'});
      final out = await api.post('/auth/logout', token: login.body!['token'] as String);
      expect(out.statusCode, 204);
      expect(errorCode(await api.post('/auth/remembered', body: {'rememberToken': login.body!['rememberToken']})),
          'remembered_not_found');
    });
  });

  group('recuperação de senha (005 US6)', () {
    String codeFrom(ContractResponse inbox) {
      final body = (inbox.body!['messages'] as List).first['body'] as String;
      return RegExp(r'\d{6}').firstMatch(body)!.group(0)!;
    }

    test('código pela caixa de demonstração troca a senha e encerra as sessões', () async {
      final old = await api.login();
      final forgot = await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
      expect(forgot.statusCode, 202);
      final code = codeFrom(await api.get('/demo/inbox', query: {'to': 'ana'}));
      expect(server.logLines.any((l) => l.contains(code)), isFalse, reason: 'código nunca no log');
      final reset = await api.post('/auth/password/reset',
          body: {'identifier': 'ana', 'code': code, 'newPassword': 'novaSenha9'});
      expect(reset.statusCode, 204);
      expect((await api.get('/me', token: old)).statusCode, 401);
      expect((await api.post('/auth/login', body: {'identifier': 'ana', 'password': 'novaSenha9'})).statusCode, 200);
      expect(errorCode(await api.post('/auth/password/reset',
          body: {'identifier': 'ana', 'code': code, 'newPassword': 'outra1234'})), 'invalid_code', reason: 'uso único');
    });

    test('conta inexistente recebe a mesma resposta; conta Google recebe a orientação', () async {
      final ghost = await api.post('/auth/password/forgot', body: {'identifier': 'fantasma@coffee.dev'});
      expect(ghost.statusCode, 202);
      await api.post('/auth/password/forgot', body: {'identifier': SeedBase.googleEmail});
      final inbox = await api.get('/demo/inbox', query: {'to': SeedBase.googleEmail});
      expect((inbox.body!['messages'] as List).first['body'], contains('Continuar com Google'));
    });

    test('código vence em 15 min', () async {
      await api.post('/auth/password/forgot', body: {'identifier': 'ana'});
      final code = codeFrom(await api.get('/demo/inbox', query: {'to': 'ana'}));
      server.clock.advance(const Duration(minutes: 16));
      expect(errorCode(await api.post('/auth/password/reset',
          body: {'identifier': 'ana', 'code': code, 'newPassword': 'novaSenha9'})), 'invalid_code');
    });

    test('caixa de demonstração desligada fora do DEMO_MODE', () async {
      final off = TestClient(buildHandler(server.variant(demoMode: false)));
      expect(errorCode(await off.get('/demo/inbox', query: {'to': 'ana'})), 'demo_disabled');
    });
  });

  group('foto de perfil (005 US2/US4)', () {
    const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0];
    test('PNG pelos bytes mágicos; texto disfarçado → 415; acima de 5 MB → 413', () async {
      final token = await api.login();
      final ok = await api.putBytes('/me/avatar', png, token: token);
      expect(ok.statusCode, 200);
      final url = ok.body!['avatarUrl'] as String;
      final got = await api.get(url.replaceFirst('/v1', ''));
      expect(got.headers['content-type'], 'image/png');
      expect(got.headers['x-content-type-options'], 'nosniff');
      // 005 T043: a foto fica fora dos filtros globais (64 KB e só JSON).
      final big = await api.putBytes('/me/avatar', [...png, ...List.filled(100 * 1024, 0)], token: token);
      expect(big.statusCode, 200, reason: 'PNG de 100 KB passa do limite global de 64 KB');
      expect((await api.post('/auth/login', body: {'x': 'y' * (64 * 1024 + 1)})).statusCode, 413,
          reason: 'as outras rotas seguem com 64 KB');
      expect((await api.putBytes('/me/avatar', '<script>'.codeUnits, token: token)).statusCode, 415);
      expect((await api.putBytes('/me/avatar', List.filled(5 * 1024 * 1024 + 1, 0), token: token)).statusCode, 413);
      expect((await api.delete('/me/avatar', token: token)).body!['avatarUrl'], isNull);
    });
  });

  group('termos (021-A)', () {
    test('versão nova bloqueia as rotas até aceitar; /me e o aceite ficam livres', () async {
      final token = await api.login();
      final pub = await api.post('/demo/legal/terms/publish',
          body: {'changesSummary': 'Novo prazo de cancelamento.'}, headers: {'X-Demo-Key': TestServer.demoKey});
      expect(pub.body!['version'], '1.1');
      final blocked = await api.get('/categories', token: token);
      expect(errorCode(blocked), 'terms_acceptance_required');
      expect((await api.get('/me', token: token)).body!['termsAccepted'], isFalse);
      expect(errorCode(await api.post('/me/legal-acceptance', token: token, body: terms)), 'terms_outdated');
      final accepted = await api.post('/me/legal-acceptance',
          token: token, body: {'termsVersion': '1.1', 'privacyVersion': '1.0'});
      expect(accepted.body!['termsAccepted'], isTrue);
      expect((await api.get('/categories', token: token)).statusCode, 200);
    });

    test('documentos públicos; tipo fora da lista → 404', () async {
      expect((await api.get('/legal')).body!['terms']['version'], '1.0');
      expect((await api.get('/legal/credits')).body!['body'], contains('Malfate'));
      expect((await api.get('/legal/outro')).statusCode, 404);
    });

    test('publicar sem a chave → 403', () async {
      expect(errorCode(await api.post('/demo/legal/terms/publish', body: {'changesSummary': 'x'})), 'demo_disabled');
    });
  });

  group('endereço (014-A)', () {
    Map<String, dynamic> address({String cep = '77001-002'}) =>
        {'cep': cep, 'street': 'Praça Girassóis', 'district': 'Plano Diretor Norte', 'block': 'Quadra 104 Norte', 'lot': '10'};

    test('CEP de Palmas, de fora, inexistente e inválido', () async {
      final token = await api.login(SeedBase.noAddressEmail);
      final ok = await api.get('/cep/77001-002', token: token);
      expect(ok.body!['city'], 'Palmas');
      expect(ok.body!['source'], 'viacep');
      expect((await api.get('/cep/77001002', token: token)).body!['source'], 'cache');
      expect(errorCode(await api.get('/cep/77500564', token: token)), 'outside_service_area');
      expect(errorCode(await api.get('/cep/01001000', token: token)), 'outside_service_area');
      expect(errorCode(await api.get('/cep/77060000', token: token)), 'cep_not_found');
      expect(errorCode(await api.get('/cep/abc', token: token)), 'invalid_cep');
    });

    test('serviço fora do ar → plano B pela faixa de Palmas, sem cache', () async {
      final token = await api.login(SeedBase.noAddressEmail);
      cep.offline = true;
      final r = await api.get('/cep/77100000', token: token);
      expect(r.body!['source'], 'fallback');
      expect(errorCode(await api.get('/cep/01001000', token: token)), 'outside_service_area');
      cep.offline = false;
      expect((await api.get('/cep/77100000', token: token)).body!['source'], 'viacep');
    });

    test('salvar: Davi passa a ter endereço; texto malicioso → 400', () async {
      final token = await api.login(SeedBase.noAddressEmail);
      final saved = await api.put('/me/address', token: token, body: address());
      expect(saved.statusCode, 200);
      expect(saved.body!['formatted'], 'Quadra 104 Norte, Praça Girassóis, Lote 10, Plano Diretor Norte, Palmas-TO');
      expect((await api.get('/me', token: token)).body!['hasAddress'], isTrue);
      for (final evil in ["'; DROP TABLE users; --", '<script>alert(1)</script>', 'Rua\u0000A', 'a' * 121]) {
        final r = await api.put('/me/address', token: token, body: address()..['street'] = evil);
        expect(r.statusCode, 400, reason: evil);
      }
      expect(errorCode(await api.put('/me/address', token: token, body: address(cep: '01001000'))),
          'outside_service_area');
    });

    test('30 consultas por minuto por conta', () async {
      final token = await api.login(SeedBase.noAddressEmail);
      for (var i = 0; i < 30; i++) {
        await api.get('/cep/77001002', token: token);
      }
      expect(errorCode(await api.get('/cep/77001002', token: token)), 'too_many_attempts');
      server.clock.advance(const Duration(minutes: 1, seconds: 1));
      expect((await api.get('/cep/77001002', token: token)).statusCode, 200);
    });
  });
}
