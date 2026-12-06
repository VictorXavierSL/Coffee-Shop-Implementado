import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/esteira/report.dart';

/// 009 T004: o relatório da esteira com uma saída falsa do `dart test -r json`.
void main() {
  String ev(Map<String, Object?> e) => jsonEncode(e);

  List<String> saida({bool falhaNoPasso = true}) => [
        'texto solto que não é JSON',
        ev({'type': 'group', 'group': {'id': 1, 'name': ''}}),
        ev({'type': 'group', 'group': {'id': 2, 'name': 'compra'}}),
        ev({'type': 'testStart', 'test': {'id': 3, 'name': 'loading test/e2e/compra_e2e_test.dart', 'groupIDs': <int>[]}}),
        ev({'type': 'testDone', 'testID': 3, 'result': 'success', 'hidden': true, 'skipped': false}),
        ev({'type': 'testStart', 'test': {'id': 4, 'name': 'compra pagamento aprovado', 'groupIDs': [1, 2]}}),
        ev({'type': 'print', 'testID': 4, 'message': 'PASSO: entrar como ana'}),
        ev({'type': 'print', 'testID': 4, 'message': 'PASSO: ver o resultado'}),
        if (falhaNoPasso) ...[
          ev({'type': 'error', 'testID': 4, 'error': 'Expected: "Compra concluída!"\n  Actual: "Pagamento recusado"\npackage:x/y.dart 10:3  main'}),
          ev({'type': 'testDone', 'testID': 4, 'result': 'failure', 'hidden': false, 'skipped': false}),
        ] else
          ev({'type': 'testDone', 'testID': 4, 'result': 'success', 'hidden': false, 'skipped': false}),
        ev({'type': 'testStart', 'test': {'id': 5, 'name': 'compra Pix expirado', 'groupIDs': [1, 2]}}),
        ev({'type': 'testDone', 'testID': 5, 'result': 'success', 'hidden': false, 'skipped': true}),
      ];

  test('falha no fluxo: aponta o fluxo e o passo, sem a pilha', () {
    final etapa = Etapa(nome: 'e2e', codigo: 1, segundos: 12.5);
    lerEventos(etapa, saida());
    expect((etapa.total, etapa.passaram, etapa.pulados), (2, 0, 1));
    expect(etapa.passou, isFalse);
    final falha = etapa.falhas.single;
    expect(falha.grupo, 'compra');
    expect(falha.passo, 'ver o resultado');
    expect(falha.mensagem, contains('Compra concluída!'));
    expect(falha.mensagem, isNot(contains('package:x')));

    final md = relatorioMd([Etapa(nome: 'analise', codigo: 0, segundos: 3), etapa]);
    expect(md, contains('❌ falhou'));
    expect(md, contains('Fluxo **compra**, passo **ver o resultado**'));
    expect(md, contains('| analise | ✅ |'));
  });

  test('tudo verde: passou, o carregamento do arquivo não conta como teste', () {
    final etapa = Etapa(nome: 'e2e', codigo: 0, segundos: 2);
    lerEventos(etapa, saida(falhaNoPasso: false));
    expect((etapa.total, etapa.passaram, etapa.pulados), (2, 1, 1));
    expect(etapa.passou, isTrue);
    expect(relatorioMd([etapa]), contains('✅ passou'));
  });

  test('etapa sem eventos (análise) vale pelo código de saída', () {
    final ok = Etapa(nome: 'analise', codigo: 0, segundos: 1);
    final ruim = Etapa(nome: 'analise', codigo: 3, segundos: 1);
    expect(ok.passou, isTrue);
    expect(ruim.passou, isFalse);
    expect(relatorioMd([ruim]), contains('saiu com o código 3'));
  });
}
