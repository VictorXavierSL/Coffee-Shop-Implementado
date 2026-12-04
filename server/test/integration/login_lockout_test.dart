import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// Limite de tentativas (002 T019; 001 research R11 L2).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('limite de tentativas', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<ContractResponse> wrong([String email = demoEmail]) =>
      api.post('/auth/login', body: {'email': email, 'password': 'senha-errada'});

  test('5 erros → 429 com tempo restante; senha certa recusada no bloqueio', () async {
    for (var i = 0; i < 4; i++) {
      expect(errorCode(await wrong()), 'invalid_credentials');
    }
    final fifth = await wrong();
    expect(fifth.statusCode, 429);
    expect(fifth.body!['error']['details']['retryAfterSeconds'], 900);
    final right = await api.post('/auth/login', body: {'email': demoEmail, 'password': demoPassword});
    expect(right.statusCode, 429);
  });

  test('liberado depois de 15 min, e o contador zera', () async {
    for (var i = 0; i < 5; i++) {
      await wrong();
    }
    server.clock.advance(const Duration(minutes: 15, seconds: 1));
    expect((await wrong()).statusCode, 401, reason: 'contador recomeçou');
    await api.login();
  });

  test('login certo zera o contador', () async {
    for (var i = 0; i < 4; i++) {
      await wrong();
    }
    await api.login();
    for (var i = 0; i < 4; i++) {
      expect((await wrong()).statusCode, 401);
    }
  });

  test('e-mail inexistente recebe o mesmo 429 na 5ª e não bloqueia a conta real', () async {
    const ghost = 'ninguem@coffee.dev';
    for (var i = 0; i < 4; i++) {
      expect(errorCode(await wrong(ghost)), 'invalid_credentials');
    }
    expect((await wrong(ghost)).statusCode, 429);
    await api.login();
  });

  test('conta inexistente e existente: mesma resposta e tempo dentro de ±100 ms (005 T056)', () async {
    Future<(ContractResponse, int)> timed(String identifier) async {
      final watch = Stopwatch()..start();
      final r = await api.post('/auth/login', body: {'identifier': identifier, 'password': 'errada12'});
      return (r, watch.elapsedMilliseconds);
    }

    // Aquece o handler e o bcrypt antes de medir.
    await timed('aquecimento');
    server.clock.advance(const Duration(minutes: 16));
    final real = <int>[], ghost = <int>[];
    ContractResponse? lastReal, lastGhost;
    for (var i = 0; i < 4; i++) {
      final (a, ta) = await timed('ana');
      final (b, tb) = await timed('fantasma$i');
      (lastReal, lastGhost) = (a, b);
      real.add(ta);
      ghost.add(tb);
    }
    expect(lastGhost!.statusCode, lastReal!.statusCode);
    expect(lastGhost.body, lastReal.body);
    double avg(List<int> xs) => xs.reduce((a, b) => a + b) / xs.length;
    expect((avg(real) - avg(ghost)).abs(), lessThanOrEqualTo(100), reason: 'real $real, inexistente $ghost');
  });

  test('sessão vence no tempo configurado (relógio injetado)', () async {
    final token = await api.login();
    expect((await api.get('/me', token: token)).statusCode, 200);
    server.clock.advance(const Duration(hours: 24, seconds: 1));
    expect(errorCode(await api.get('/me', token: token)), 'unauthorized');
  });

  test('logout encerra a sessão; o log de acesso negado não tem o token', () async {
    final token = await api.login();
    expect((await api.post('/auth/logout', token: token)).statusCode, 204);
    expect((await api.get('/me', token: token)).statusCode, 401);
    expect(server.logLines.join('\n'), isNot(contains(token)));
    expect(server.logLines.any((l) => l.contains('acesso negado')), isTrue);
  });
}
