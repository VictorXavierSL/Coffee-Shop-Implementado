import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 028 T009: cartão de entrega, botão grande da rua e a folha do resultado na porta.
void main() {
  testWidgets('cartão: título, linhas e selos como texto; ações tocam', (tester) async {
    var taken = 0;
    await tester.pumpWidget(themed(DeliveryCardComponent(
      viewModel: DeliveryCardFactory.make(
        title: '<b>Centro (Taquaralto)</b>',
        lines: const ['17,4 km da loja', '2 itens · esperando há 12 min'],
        badges: const ['Designada pelo ADM'],
        actions: [DeliveryCardAction(label: 'Pegar entrega', onTap: () => taken++, primary: true)],
      ),
    )));
    expect(find.text('<b>Centro (Taquaralto)</b>'), findsOneWidget);
    expect(find.text('Designada pelo ADM'), findsOneWidget);
    await tester.tap(find.text('Pegar entrega'));
    expect(taken, 1);
  });

  testWidgets('botão grande: no mínimo 64 de altura; desativado não toca', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(Column(children: [
      BigActionButtonComponent(viewModel: BigActionButtonFactory.make(label: 'Cheguei', icon: Icons.flag, onPressed: () => taps++)),
      BigActionButtonComponent(viewModel: BigActionButtonFactory.make(label: 'Iniciar viagem', icon: Icons.two_wheeler)),
    ])));
    expect(tester.getSize(find.byType(BigActionButtonComponent).first).height, greaterThanOrEqualTo(64));
    await tester.tap(find.text('Cheguei'));
    await tester.tap(find.text('Iniciar viagem'));
    expect(taps, 1);
  });

  testWidgets('folha do resultado: três opções; texto da confirmação; tema escuro', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(themed(
      OutcomeSheetComponent(
        viewModel: OutcomeSheetFactory.make(title: 'Como foi na porta?', options: [
          for (final (label, tone) in const [
            ('Cliente recebeu', BigActionTone.success),
            ('Cliente ausente', BigActionTone.warning),
            ('Recusado', BigActionTone.danger),
          ])
            OutcomeOption(label: label, icon: Icons.circle, tone: tone, onSelected: () => picked.add(label)),
        ]),
      ),
      dark: true,
    ));
    await tester.tap(find.text('Cliente ausente'));
    expect(picked, ['Cliente ausente']);
    expect(OutcomeSheetFactory.confirmText('Recusado'), 'Confirmar: Recusado?');
    expect(tester.takeException(), isNull);
  });
}
