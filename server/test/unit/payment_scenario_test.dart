import 'dart:math';

import 'package:coffee_server/src/payments/payment_gateway.dart';
import 'package:coffee_server/src/payments/payment_scenario.dart';
import 'package:test/test.dart';

/// 007 research R4: ordem recusa > estorno > aprova; `random` ignora as marcas; SC-004.
void main() {
  const approve = PaymentScenario.alwaysApprove;
  const decline = PaymentScenario.alwaysDecline;
  const refund = PaymentScenario.refundAfterApproval;

  /// Sorteio que sempre cai em [value].
  Random fixed(double value) => _FixedRandom(value);

  test('ordem: algum "sempre recusa" vence; depois "sempre estorna"; todos "sempre aprova" aprovam', () {
    final r = fixed(0.99); // sorteio que recusaria
    expect(PaymentScenario.decide([approve, decline, refund], random: r), PaymentOutcome.decline);
    expect(PaymentScenario.decide([approve, refund], random: r), PaymentOutcome.refundAfterApproval);
    expect(PaymentScenario.decide([approve, approve], random: r), PaymentOutcome.approve);
  });

  test('comum (ou misturado com comum) vai para o sorteio com a chance de aprovação', () {
    expect(PaymentScenario.decide([null], random: fixed(0.79)), PaymentOutcome.approve);
    expect(PaymentScenario.decide([null], random: fixed(0.80)), PaymentOutcome.decline);
    expect(PaymentScenario.decide([approve, null], random: fixed(0.99)), PaymentOutcome.decline);
  });

  test('PAYMENT_SIMULATION=random ignora as marcas', () {
    expect(PaymentScenario.decide([decline], random: fixed(0.1), mode: 'random'), PaymentOutcome.approve);
    expect(PaymentScenario.confirmationFails([refund], mode: 'random'), isFalse);
    expect(PaymentScenario.confirmationFails([refund]), isTrue);
    expect(PaymentScenario.confirmationFails([refund, decline]), isFalse);
  });

  test('SC-004: 100 tentativas comuns com sorteio fixo aprovam entre 70% e 90%', () {
    final random = Random(42);
    var approved = 0;
    for (var i = 0; i < 100; i++) {
      if (PaymentScenario.decide([null], random: random) == PaymentOutcome.approve) approved++;
    }
    expect(approved, inInclusiveRange(70, 90));
  });

  test('banco simulado: espera dentro da faixa e o "sempre estorna" sai aprovado do banco', () async {
    final waits = <Duration>[];
    final gateway = SimulatedPaymentGateway(
      random: Random(1),
      delayMin: const Duration(milliseconds: 1000),
      delayMax: const Duration(milliseconds: 3000),
      wait: (d) async => waits.add(d),
    );
    ChargeRequest charge(List<String?> s) =>
        ChargeRequest(attemptId: 'pay_1', amountCents: 1490, method: 'credit', scenarios: s);
    expect((await gateway.charge(charge([refund]))).status, GatewayStatus.approved);
    final declined = await gateway.charge(charge([decline]));
    expect(declined.status, GatewayStatus.declined);
    expect(declined.reason, isNotEmpty);
    expect(waits, everyElement(allOf(greaterThanOrEqualTo(const Duration(seconds: 1)), lessThanOrEqualTo(const Duration(seconds: 3)))));
  });
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final double value;
  @override
  double nextDouble() => value;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => false;
}
