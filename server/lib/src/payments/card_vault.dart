/// Cofre de cartões (011-A). O simulado não guarda nada do número: o app de demonstração só
/// grava bandeira, 4 últimos, nome e validade. Para um cofre real (tokenização do adquirente),
/// implementar [CardVault] e devolver o token em [tokenize] (docs/SIMULACOES.md).
abstract interface class CardVault {
  /// Recebe o número limpo e devolve uma referência opaca para cobrar depois, ou `null`.
  /// O número nunca é gravado nem registrado aqui.
  Future<String?> tokenize(String digits);
}

class SimulatedCardVault implements CardVault {
  const SimulatedCardVault();

  @override
  Future<String?> tokenize(String digits) async => null;
}
