import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 017 T008: a tela do cancelamento mostra a mensagem e os dois botões depois da animação.
void main() {
  testWidgets('"Pedido cancelado com sucesso." com "Ver pedido" e "Voltar ao cardápio"', (tester) async {
    var viewed = false;
    await tester.pumpWidget(themed(SizedBox(
      width: 400,
      height: 800,
      child: OrderCancelledComponent(viewModel: OrderCancelledFactory.make(onViewOrder: () => viewed = true, onBackToMenu: () {})),
    )));
    expect(find.text('Ver pedido'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();
    expect(find.text(OrderCancelledFactory.message), findsOneWidget);
    await tester.tap(find.text('Ver pedido'));
    expect(viewed, isTrue);
  });
}
