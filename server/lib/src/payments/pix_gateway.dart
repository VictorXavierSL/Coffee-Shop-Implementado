import 'dart:math';

import 'package:qr/qr.dart';

import 'br_code.dart';
import 'gateway_confirmation.dart';
import 'payment_scenario.dart';

/// Resultado que o banco simulado vai dar ao Pix, sorteado na criação (015 research R3).
enum PixOutcome { paid, declined, refunded }

/// Cobrança criada pelo banco: o código e o que (e quando) o banco vai responder.
class PixIssue {
  const PixIssue({required this.txid, required this.code, required this.outcome, required this.settleAfter});
  final String txid;
  final String code;

  /// Nunca sai pela API: só o `PixSettler` aplica, quando chega a hora.
  final PixOutcome outcome;
  final Duration settleAfter;
}

/// Ponto de extensão do Pix (constitution VII). Para um Pix real, implemente esta interface com o
/// PSP escolhido (código e QR do banco, aviso de pagamento por webhook) e troque o
/// [SimulatedPixGateway] em `createContext` (docs/SIMULACOES.md, seção Pix).
abstract interface class PixGateway {
  PixIssue issue({required int amountCents, required List<String?> scenarios});
}

/// Pix simulado: BR Code impagável ([BrCode]), resultado pelos cenários da 007 e resposta do
/// banco entre [settleMin] e [settleMax] depois da criação.
class SimulatedPixGateway implements PixGateway {
  SimulatedPixGateway({
    Random? random,
    this.approvalRate = 0.8,
    this.mode = 'scenarios',
    this.settleMin = const Duration(seconds: 5),
    this.settleMax = const Duration(seconds: 15),
  }) : _random = random ?? Random.secure();

  final Random _random;
  final double approvalRate;
  final String mode;
  late final GatewayConfirmation _confirmation = GatewayConfirmation(random: _random, approvalRate: approvalRate);
  final Duration settleMin;
  final Duration settleMax;

  @override
  PixIssue issue({required int amountCents, required List<String?> scenarios}) {
    final txid = BrCode.newTxid(_random);
    // Cafés de cenário primeiro; os comuns vão ao bloco de confirmação do gateway (simulado,
    // `gateway_confirmation.dart`), o mesmo do cartão.
    final decided = PaymentScenario.decideWith(scenarios,
        confirmation: _confirmation,
        request: GatewayConfirmationRequest(reference: txid, amountCents: amountCents, method: 'pix'),
        mode: mode);
    final outcome = switch (decided) {
      PaymentOutcome.decline => PixOutcome.declined,
      PaymentOutcome.refundAfterApproval => PixOutcome.refunded,
      PaymentOutcome.approve => PixOutcome.paid,
    };
    final spread = settleMax.inMilliseconds - settleMin.inMilliseconds;
    final after = settleMin + Duration(milliseconds: spread <= 0 ? 0 : _random.nextInt(spread + 1));
    return PixIssue(txid: txid, code: BrCode.build(amountCents, txid), outcome: outcome, settleAfter: after);
  }
}

/// Matriz do QR Code do mesmo texto do código (pacote `qr`, emenda 2.2.0): `size` linhas de
/// `0`/`1`, 1 = módulo escuro. Guardada em memória por código (o QR de um texto nunca muda).
abstract final class PixQr {
  static final _cache = <String, Map<String, Object>>{};

  static Map<String, Object> matrix(String code) {
    final hit = _cache[code];
    if (hit != null) return hit;
    final image = QrImage(QrCode(payload: QrPayload.fromString(code), errorCorrectLevel: QrErrorCorrectLevel.medium));
    final size = image.moduleCount;
    final rows = [
      for (var y = 0; y < size; y++)
        String.fromCharCodes([for (var x = 0; x < size; x++) image.isDark(y, x) ? 0x31 : 0x30]),
    ];
    if (_cache.length > 500) _cache.clear();
    return _cache[code] = {'size': size, 'rows': rows};
  }
}
