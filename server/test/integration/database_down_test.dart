import 'dart:convert';
import 'dart:io';

import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';

/// Banco fora (002 T037). Usa uma porta onde não há Postgres; não precisa de banco.
void main() {
  final config = Config(databasePassword: 'x', databasePort: 1, bcryptCost: 4);

  test('GET /health → 503 com database down', () async {
    final ctx = createContext(config, log: (_) {});
    final api = TestClient(buildHandler(ctx));
    final r = await api.get('/health');
    expect(r.statusCode, 503);
    expect(errorCode(r), 'service_unavailable');
    expect(r.body!['error']['details']['database'], 'down');
    await ctx.db.close();
  });

  test('rota com banco fora → 503, nunca 500', () async {
    final ctx = createContext(config, log: (_) {});
    final api = TestClient(buildHandler(ctx));
    final r = await api.post('/auth/login', body: {'email': 'ana@coffee.dev', 'password': '123456'});
    expect(r.statusCode, 503);
    await ctx.db.close();
  });

  test('bin/server.dart sem banco sai com código 1 e a mensagem clara', () async {
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['run', 'bin/server.dart'],
      environment: {'DATABASE_PORT': '1', 'DATABASE_PASSWORD': 'x'},
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    expect(result.exitCode, 1);
    expect(result.stderr as String, contains('Banco de dados indisponível em localhost:1'));
    expect(result.stderr as String, isNot(contains('x\n')));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
