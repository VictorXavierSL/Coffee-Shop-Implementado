import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 027 T006: resumo em R$, gráfico com os números em texto, ranking e linha do status.
void main() {
  testWidgets('resumo: lucro em destaque, negativo em atenção, aviso de custo', (tester) async {
    await tester.pumpWidget(themed(MoneySummaryCardComponent(
      viewModel: MoneySummaryCardFactory.make(
        title: 'Resumo',
        rows: const [
          MoneySummaryRow(label: 'Faturamento', value: r'R$ 100,00'),
          MoneySummaryRow(label: 'Lucro', value: r'-R$ 5,00', strong: true, negative: true),
        ],
        warning: '2 produtos sem custo: o lucro pode estar maior que o real.',
      ),
    )));
    expect(find.text(r'R$ 100,00'), findsOneWidget);
    expect(find.text('2 produtos sem custo: o lucro pode estar maior que o real.'), findsOneWidget);
    expect(find.bySemanticsLabel(r'Lucro: -R$ 5,00'), findsOneWidget);
  });

  testWidgets('gráfico: semântica por barra e tabela só dos pontos com movimento; vazio avisa', (tester) async {
    BarChartPoint p(String label, double r, double l) =>
        BarChartPoint(label: label, primary: r, secondary: l, primaryText: 'R\$ $r', secondaryText: 'R\$ $l');
    await tester.pumpWidget(themed(SingleChildScrollView(
      child: BarChartComponent(viewModel: BarChartFactory.make(points: [p('10h', 0, 0), p('11h', 30, 12), p('12h', 10, -4)])),
    )));
    expect(find.bySemanticsLabel(RegExp(r'^11h: Faturamento R\$ 30')), findsOneWidget);
    expect(find.text('Lucro R\$ -4.0'), findsOneWidget);
    expect(find.text('Faturamento R\$ 0.0'), findsNothing, reason: 'ponto sem movimento fica fora da tabela');

    await tester.pumpWidget(themed(BarChartComponent(viewModel: BarChartFactory.make(points: [p('10h', 0, 0)]))));
    expect(find.text('Nenhum pedido neste período.'), findsOneWidget);
  });

  testWidgets('ranking: posições, nome como texto e vazio', (tester) async {
    await tester.pumpWidget(themed(Column(children: [
      RankingListComponent(
        viewModel: RankingListFactory.make(title: 'Mais pedidos', entries: const [
          RankingEntry(title: '<b>Caffe Mocha</b>', detail: r'R$ 120,00', value: '8 un.'),
        ]),
      ),
      RankingListComponent(viewModel: RankingListFactory.make(title: 'Mais bem avaliados', entries: const [], emptyText: 'Sem cafés com 3 avaliações.')),
    ])));
    expect(find.text('<b>Caffe Mocha</b>'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Sem cafés com 3 avaliações.'), findsOneWidget);
  });

  testWidgets('status: cor sempre com texto; plano B é amarelo; tema escuro', (tester) async {
    final vm = HealthRowFactory.make(label: 'Serviço de CEP', state: 'fallback', simulated: true);
    expect((vm.stateText, vm.tone, vm.detail), ('Usando plano B', HealthTone.warning, 'simulado'));
    expect(HealthRowFactory.make(label: 'Banco', state: 'down').tone, HealthTone.down);
    await tester.pumpWidget(themed(HealthRowComponent(viewModel: vm), dark: true));
    expect(find.text('Usando plano B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
