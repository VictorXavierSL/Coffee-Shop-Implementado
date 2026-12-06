import 'package:api_contract/api_contract.dart';
import 'package:core/core.dart';

import 'api_client_caller.dart';

/// Bateria do contrato contra o servidor real, pelo `HttpApiClient` (001 T014 / 002 T030).
///
/// Só roda com o servidor de pé:
/// `flutter test test/contract/server_contract_test.dart --dart-define=CONTRACT_BASE_URL=http://localhost:8080/v1`
/// (com `DEMO_RESET_KEY` também: `--dart-define=CONTRACT_DEMO_KEY=...`).
/// Sem a variável, os testes ficam pulados e nada depende de servidor (002 T038).
///
/// Os casos de relógio (sessão vencida, fim do bloqueio) e de modo de demonstração desligado
/// rodam no próprio `server/` (`dart test`), que injeta o relógio.
void main() {
  const baseUrl = String.fromEnvironment('CONTRACT_BASE_URL');
  const demoKey = String.fromEnvironment('CONTRACT_DEMO_KEY');
  if (baseUrl.isEmpty) return;

  final caller = callerFor(HttpApiClient(baseUrl));
  runContractSuite(ContractTarget(
    makeClient: () => caller,
    demoKey: demoKey.isEmpty ? null : demoKey,
    // 009: o segundo cliente é o Davi do seed (senha 123456, termos aceitos). Sem isso, as regras
    // "pedido de outra conta → 404" das 016–020 quebravam por HTTP.
    otherUserToken: () async {
      final r = await caller(ContractRequest(
          method: 'POST', path: '/auth/login', body: {'identifier': 'davi', 'password': demoPassword}));
      return r.body!['token'] as String;
    },
    // Restaura o seed antes de cada teste (sem a chave, os testes que mudam dados podem colidir).
    prepare: demoKey.isEmpty
        ? null
        : () async {
            await caller(ContractRequest(method: 'POST', path: '/demo/reset', headers: {'X-Demo-Key': demoKey}));
          },
  ));
}
