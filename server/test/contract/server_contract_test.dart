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
    demoKey: TestServer.demoKey,
    makeDemoOffClient: () => handlerCaller(demoOff),
    otherUserToken: () async {
      await server.ctx.db.query('''
        INSERT INTO users (id, name, email, username, password_hash, role, member_since)
        VALUES ('u_2', 'Bruno Lima', 'bruno@coffee.dev', 'bruno', @hash, 'cliente', '2026-05-01T10:00:00Z')''',
          {'hash': server.ctx.hasher.hash('654321')});
      return (await server.ctx.sessions.create('u_2')).token;
    },
  ));
}
