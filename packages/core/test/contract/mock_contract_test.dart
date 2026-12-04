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
      db.accounts.acceptances.add({'userId': 'u_2', 'termsVersion': '1.0', 'privacyVersion': '3.0'});
      return db.issueSession('u_2').token;
    },
    // 024: troca de papel direto no simulador (a tela da 026 ainda não existe) e tentativas negadas.
    setRole: (email, role) async {
      db.users.firstWhere((u) => u['email'] == email)['role'] = role;
    },
    deniedCount: () async => db.admin.denials.length,
    // 030: troca de situação direto no simulador (as ações do ADM vêm com a 026).
    setStatus: (email, status, {reason}) async {
      db.users.firstWhere((u) => u['email'] == email)
        ..['status'] = status
        ..['statusReason'] = reason;
    },
  ));
}
