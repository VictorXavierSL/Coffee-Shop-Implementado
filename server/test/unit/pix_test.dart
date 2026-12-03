import 'dart:math';

import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

/// 015: código copia e cola (BR Code), matriz do QR e sorteio do banco simulado do Pix.
void main() {
  const txid = 'ABCDEFGHIJKLMNOPQRSTUVWXY';

  group('BrCode', () {
    test('CRC16-CCITT com o vetor conhecido "123456789" → 29B1', () {
      expect(BrCode.crc16('123456789'), '29B1');
    });

    test('campos, tamanhos e CRC do código', () {
      final code = BrCode.build(1490, txid);
      expect(code, startsWith('000201'));
      expect(code, contains('0014br.gov.bcb.pix0122pix@coffeeshop.invalid'));
      expect(code, contains('5303986'));
      expect(code, contains('540514.90'));
      expect(code, contains('5802BR'));
      expect(code, contains('5924COFFEE SHOP DEMONSTRACAO'));
      expect(code, contains('6006PALMAS'));
      expect(code, contains('62290525$txid'));
      expect(code.substring(code.length - 8, code.length - 4), '6304');
      expect(code.substring(code.length - 4), BrCode.crc16(code.substring(0, code.length - 4)));
      expect(BrCode.build(5, txid), contains('54040.05'));
    });

    test('txid fora do formato é recusado; um txid novo tem 25 letras ou números', () {
      expect(() => BrCode.build(100, 'curto'), throwsArgumentError);
      final fresh = BrCode.newTxid(Random(1));
      expect(RegExp(r'^[A-Za-z0-9]{25}$').hasMatch(fresh), isTrue);
      expect(BrCode.newTxid(Random(2)), isNot(fresh));
    });
  });

  test('matriz do QR: size linhas de size caracteres 0/1, com os quadrados de posição', () {
    final m = PixQr.matrix(BrCode.build(1490, txid));
    final size = m['size'] as int;
    final rows = (m['rows'] as List).cast<String>();
    expect(size, inInclusiveRange(21, 177));
    expect(rows, hasLength(size));
    expect(rows.every((r) => r.length == size && RegExp(r'^[01]+$').hasMatch(r)), isTrue);
    // Quadrado de posição no canto superior esquerdo: 7 módulos escuros na primeira linha.
    expect(rows.first.substring(0, 7), '1111111');
    expect(rows[1].substring(0, 7), '1000001');
  });

  group('SimulatedPixGateway', () {
    PixIssue issue(List<String?> scenarios, {int seed = 3}) => SimulatedPixGateway(
          random: Random(seed),
          settleMin: const Duration(seconds: 5),
          settleMax: const Duration(seconds: 15),
        ).issue(amountCents: 1490, scenarios: scenarios);

    test('segue os cenários da 007: aprova, recusa e estorna', () {
      expect(issue(['always_approve']).outcome, PixOutcome.paid);
      expect(issue(['always_decline', 'always_approve']).outcome, PixOutcome.declined);
      expect(issue(['refund_after_approval']).outcome, PixOutcome.refunded);
    });

    test('responde entre 5 e 15 s e cada cobrança tem um código diferente', () {
      final a = issue(['always_approve'], seed: 1);
      final b = issue(['always_approve'], seed: 2);
      for (final i in [a, b]) {
        expect(i.settleAfter.inMilliseconds, inInclusiveRange(5000, 15000));
        expect(i.code, contains(i.txid));
      }
      expect(a.code, isNot(b.code));
    });
  });
}
