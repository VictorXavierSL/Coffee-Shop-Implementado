import 'dart:math';

/// Resposta do gateway de pagamento à confirmação de uma cobrança.
enum GatewayDecision { approved, declined }

/// O que o servidor manda ao gateway para confirmar uma cobrança (cartão ou Pix). Nunca o número
/// completo nem o código de segurança do cartão.
class GatewayConfirmationRequest {
  const GatewayConfirmationRequest({required this.reference, required this.amountCents, required this.method});

  /// Identificador da cobrança no servidor (tentativa de pagamento ou `txid` do Pix).
  final String reference;
  final int amountCents;

  /// `pix`, `credit` ou `debit`.
  final String method;
}

// ======================================================================================
// BLOCO DE CONFIRMAÇÃO DO GATEWAY DE PAGAMENTO — SIMULADO
//
// Num sistema real, é aqui que o servidor confirma a cobrança com o gateway de pagamento:
//
//   POST [GatewayConfirmation.endpoint]
//   { "reference": "...", "amount": 1490, "currency": "BRL", "method": "credit" }
//   → { "status": "approved" } ou { "status": "declined" }
//
// Na demonstração NÃO existe gateway: este arquivo só sorteia a resposta (aprova com a chance
// [GatewayConfirmation.approvalRate]). Para tornar real, troque o corpo de [GatewayConfirmation.respond]
// pela chamada HTTP ao gateway escolhido (com a chave dele em variável de ambiente) e mantenha a
// mesma resposta ([GatewayDecision]). Nada mais no servidor, no contrato ou no app muda.
//
// Os cafés de cenário da demonstração (sempre aprova, sempre recusa, sempre estorna) NÃO passam por
// aqui: eles são decididos antes, em `PaymentScenario.forced` (docs/SIMULACOES.md).
// ======================================================================================
class GatewayConfirmation {
  GatewayConfirmation({Random? random, this.approvalRate = 0.8}) : _random = random ?? Random.secure();

  /// Endereço que o gateway real teria. **Fictício**: nenhuma chamada sai do servidor.
  static const endpoint = 'https://gateway-de-pagamento.exemplo/v1/confirmations';

  final Random _random;

  /// Chance de aprovar (`PAYMENT_APPROVAL_RATE`, padrão 0.8).
  final double approvalRate;

  /// **Simulado**: só sorteia a resposta. Substituir pela chamada ao gateway real.
  GatewayDecision respond(GatewayConfirmationRequest request) =>
      _random.nextDouble() < approvalRate ? GatewayDecision.approved : GatewayDecision.declined;
}
