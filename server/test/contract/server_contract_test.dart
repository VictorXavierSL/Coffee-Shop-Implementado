import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/test_db.dart';

/// Bateria do contrato 1.0.0 (a mesma do simulador) contra o servidor com o banco de teste.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('bateria de contrato do servidor', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);

  final handler = buildHandler(server.ctx);
  final demoOff = buildHandler(server.variant(demoMode: false));

  runContractSuite(ContractTarget(
    prepare: server.reset,
    makeClient: () => handlerCaller(handler),
    advanceClock: server.clock.advance,
    runJobs: () => PixSettler(server.ctx).tick(),
    demoKey: TestServer.demoKey,
    makeDemoOffClient: () => handlerCaller(demoOff),
    otherUserToken: () async {
      await server.ctx.db.query('''
        INSERT INTO users (id, name, email, username, password_hash, role, member_since)
        VALUES ('u_2', 'Bruno Lima', 'bruno@coffee.dev', 'bruno', @hash, 'cliente', '2026-05-01T10:00:00Z')''',
          {'hash': server.ctx.hasher.hash('654321')});
      // Onda 2: sem o aceite dos termos a barreira da 021-A responderia 403 antes do 404.
      await server.ctx.db.query('''
        INSERT INTO legal_acceptances (id, user_id, terms_version, privacy_version, accepted_at, origin)
        VALUES ('acc_u_2', 'u_2', '1.0', '2.0', '2026-12-02T00:00:00Z', 'register')''');
      return (await server.ctx.sessions.create('u_2')).token;
    },
    // 024: troca de papel direto no banco (a tela da 026 ainda não existe) e tentativas negadas.
    setRole: (email, role) async {
      await server.ctx.db.query('UPDATE users SET role = @r WHERE email = @e', {'r': role, 'e': email});
    },
    deniedCount: () async => (await server.ctx.db.query('SELECT count(*)::int FROM access_denials')).first[0] as int,
    // 030: troca de situação direto no banco (as ações do ADM vêm com a 026).
    setStatus: (email, status, {reason}) async {
      await server.ctx.db.query(
          'UPDATE users SET status = @s, status_reason = @r WHERE email = @e', {'s': status, 'r': reason, 'e': email});
    },
  ));
}
