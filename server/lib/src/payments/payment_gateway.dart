import 'dart:async';
import 'dart:math';

import 'gateway_confirmation.dart';
import 'payment_scenario.dart';

/// O que o servidor manda ao banco. Nunca o número completo nem o código de segurança do cartão
/// (007 research R9): o código é conferido e descartado antes.
class ChargeRequest {
  const ChargeRequest({
    required this.attemptId,
    required this.amountCents,
    required this.method,
    required this.scenarios,
    this.cardBrand,
    this.cardLast4,
  });

  final String attemptId;
  final int amountCents;

  /// `pix`, `credit` ou `debit`.
  final String method;

  /// Marcas de cenário dos produtos (só o banco simulado olha).
  final List<String?> scenarios;
  final String? cardBrand;
  final String? cardLast4;
}

enum GatewayStatus { approved, declined }

class GatewayResult {
  const GatewayResult(this.status, {this.reason});
  final GatewayStatus status;

  /// Texto para o cliente quando não aprova.
  final String? reason;
}

/// Ponto de extensão do banco (007 FR-010, constitution VII). O app e o contrato não sabem qual
/// implementação está ligada; para usar um banco real, implemente esta interface em
/// `server/lib/src/payments/` e troque o [SimulatedPaymentGateway] em `createContext`.
abstract interface class PaymentGateway {
  Future<GatewayResult> charge(ChargeRequest request);
  /// Estorno; [amountCents] parcial no cancelamento (017 R4), `null` = o valor todo.
  Future<void> refund(String attemptId, String reason, {int? amountCents});
}

/// Banco simulado (docs/SIMULACOES.md, seção Pagamento): espera de [delayMin] a [delayMax] e
/// decide pelos cenários dos produtos ([PaymentScenario.decide]).
class SimulatedPaymentGateway implements PaymentGateway {
  SimulatedPaymentGateway({
    Random? random,
    this.approvalRate = 0.8,
    this.mode = 'scenarios',
    this.delayMin = const Duration(seconds: 1),
    this.delayMax = const Duration(seconds: 3),
    Future<void> Function(Duration)? wait,
  })  : _random = random ?? Random(),
        _wait = wait ?? ((d) => Future<void>.delayed(d));

  final Random _random;
  final double approvalRate;
  final String mode;
  late final GatewayConfirmation _confirmation = GatewayConfirmation(random: _random, approvalRate: approvalRate);
  final Duration delayMin;
  final Duration delayMax;
  final Future<void> Function(Duration) _wait;

  static const declinedReason = 'Pagamento recusado pelo banco. Tente outra forma de pagamento.';

  /// O banco só aprova ou recusa. O "sempre estorna" é aprovado aqui; quem falha depois é a
  /// confirmação do pedido, no servidor ([PaymentScenario.confirmationFails]).
  @override
  Future<GatewayResult> charge(ChargeRequest request) async {
    final spread = delayMax.inMilliseconds - delayMin.inMilliseconds;
    final delay = delayMin + Duration(milliseconds: spread <= 0 ? 0 : _random.nextInt(spread + 1));
    if (delay > Duration.zero) await _wait(delay);
    // Cafés de cenário primeiro; os comuns vão ao bloco de confirmação do gateway (simulado,
    // `gateway_confirmation.dart`).
    final outcome = PaymentScenario.decideWith(request.scenarios,
        confirmation: _confirmation,
        request: GatewayConfirmationRequest(
            reference: request.attemptId, amountCents: request.amountCents, method: request.method),
        mode: mode);
    return outcome == PaymentOutcome.decline
        ? const GatewayResult(GatewayStatus.declined, reason: declinedReason)
        : const GatewayResult(GatewayStatus.approved);
  }

  @override
  Future<void> refund(String attemptId, String reason, {int? amountCents}) async {}
}
