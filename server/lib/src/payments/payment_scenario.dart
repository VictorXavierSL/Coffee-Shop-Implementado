import 'dart:math';

import 'gateway_confirmation.dart';

/// Resultado que o banco simulado vai dar (007 research R4).
enum PaymentOutcome {
  approve,
  decline,

  /// Aprova e depois estorna: "a confirmação do pedido falhou depois" (FR-006).
  refundAfterApproval,
}

/// Decide o resultado pelos cenários de demonstração dos produtos do pedido. Função pura:
/// o sorteio vem de [random], para os testes fixarem o resultado.
abstract final class PaymentScenario {
  static const alwaysApprove = 'always_approve';
  static const alwaysDecline = 'always_decline';
  static const refundAfterApproval = 'refund_after_approval';

  /// [scenarios]: a marca de cada produto do pedido (`null` = comum). Ordem: algum "sempre recusa"
  /// → recusado; algum "sempre estorna" → estornado; todos "sempre aprova" → aprovado; senão sorteio
  /// com [approvalRate]. Com [mode] `random`, as marcas são ignoradas (como remover, FR-009).
  static PaymentOutcome decide(
    Iterable<String?> scenarios, {
    required Random random,
    double approvalRate = 0.8,
    String mode = 'scenarios',
  }) =>
      decideWith(scenarios,
          confirmation: GatewayConfirmation(random: random, approvalRate: approvalRate),
          request: const GatewayConfirmationRequest(reference: 'teste', amountCents: 0, method: 'credit'),
          mode: mode);

  /// Camada de demonstração: o resultado fixo dos cafés de cenário, ou `null` (café comum, ou
  /// marcas desligadas com `PAYMENT_SIMULATION=random`) — aí quem responde é o gateway.
  static PaymentOutcome? forced(Iterable<String?> scenarios, {String mode = 'scenarios'}) {
    final marks = scenarios.toList();
    if (mode != 'scenarios' || marks.isEmpty) return null;
    if (marks.contains(alwaysDecline)) return PaymentOutcome.decline;
    if (marks.contains(refundAfterApproval)) return PaymentOutcome.refundAfterApproval;
    if (marks.every((m) => m == alwaysApprove)) return PaymentOutcome.approve;
    return null;
  }

  /// Cenário primeiro; sem cenário, a resposta do bloco de confirmação do gateway
  /// ([GatewayConfirmation], `gateway_confirmation.dart`).
  static PaymentOutcome decideWith(
    Iterable<String?> scenarios, {
    required GatewayConfirmation confirmation,
    required GatewayConfirmationRequest request,
    String mode = 'scenarios',
  }) =>
      forced(scenarios, mode: mode) ??
      (confirmation.respond(request) == GatewayDecision.approved ? PaymentOutcome.approve : PaymentOutcome.decline);

  /// Depois de aprovado, a confirmação do pedido "falha" e o valor é estornado (US1 cenário 4):
  /// algum produto "sempre estorna" e nenhum "sempre recusa", com as marcas ligadas.
  static bool confirmationFails(Iterable<String?> scenarios, {String mode = 'scenarios'}) {
    final marks = scenarios.toList();
    return mode == 'scenarios' && !marks.contains(alwaysDecline) && marks.contains(refundAfterApproval);
  }
}
