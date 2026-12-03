import 'package:api_contract/api_contract.dart';
import 'package:core/core.dart';

import 'api_client_caller.dart';

/// Bateria do contrato contra o simulador em memória (sempre roda, sem servidor).
void main() {
  const demoKey = 'chave-de-teste-do-simulador';
  late DateTime clock;
  late MockDatabase db;

  ContractCaller wrap(MockApiClient inner) =>
      callerFor(AuthorizedApiClient(inner: inner, sessionStore: InMemorySessionStore()));

  runContractSuite(ContractTarget(
    prepare: () async {
      clock = DateTime.now().toUtc();
      db = MockDatabase(now: () => clock);
      // 015: o banco do Pix só responde pelo atalho (o prazo vence antes, contrato regra 7).
      db.cart.pixSettleAfter = null;
    },
    makeClient: () => wrap(MockApiClient(
      database: db,
      latency: Duration.zero,
      demoMode: true,
      demoKey: demoKey,
    )),
    advanceClock: (d) => clock = clock.add(d),
    runJobs: () async => db.cart.tickPix(),
    demoKey: demoKey,
    makeDemoOffClient: () => wrap(MockApiClient(database: db, latency: Duration.zero)),
    otherUserToken: () async {
      db.users.add({
        'id': 'u_2',
        'name': 'Bruno Lima',
        'email': 'bruno@coffee.dev',
        'username': 'bruno',
        'role': 'cliente',
        'passwordHash': MockDatabase.testHash('654321'),
        'avatarUrl': null,
        'memberSince': '2026-05-01T10:00:00Z',
        'address': null,
      });
      db.accounts.acceptances.add({'userId': 'u_2', 'termsVersion': '1.0', 'privacyVersion': '1.0'});
      return db.issueSession('u_2').token;
    },
  ));
}
