import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 023: adicional com limite e item do carrinho com resumo e "Editar".
void main() {
  Widget host(Widget child) => MaterialApp(theme: AppTheme.light(), home: Scaffold(body: child));

  test('no limite o "+" para e a dica "Máximo 2" aparece; esgotado não soma', () {
    final at = ExtraStepperRowFactory.make(
        name: 'Dose', priceLabel: '+ R\$ 3,00', quantity: 2, max: 2, onIncrement: () {}, onDecrement: () {});
    expect(at.stepper.canIncrement, isFalse);
    expect((at.atLimit, at.limitHint), (true, 'Máximo 2'));
    final off = ExtraStepperRowFactory.make(
        name: 'Chantilly', priceLabel: '+ R\$ 2,50', quantity: 0, max: 1, isAvailable: false, onIncrement: () {});
    expect(off.stepper.canIncrement, isFalse);
  });

  testWidgets('linha mostra nome, preço e a dica no limite', (tester) async {
    await tester.pumpWidget(host(ExtraStepperRowComponent(
      viewModel: ExtraStepperRowFactory.make(
          name: 'Dose extra de espresso', priceLabel: '+ R\$ 3,00', quantity: 2, max: 2, onIncrement: () {}),
    )));
    expect(find.text('Dose extra de espresso'), findsOneWidget);
    expect(find.text('+ R\$ 3,00 · Máximo 2'), findsOneWidget);
  });

  testWidgets('item do carrinho mostra o resumo e "Editar" chama o callback', (tester) async {
    var edits = 0;
    await tester.pumpWidget(host(CartItemTileComponent(
      viewModel: CartItemTileFactory.make(
        title: 'Caffe Mocha',
        subtitle: 'M',
        quantity: 1,
        customizationSummary: 'Aveia · +2 doses',
        onEdit: () => edits++,
      ),
    )));
    expect(find.text('Aveia · +2 doses'), findsOneWidget);
    await tester.tap(find.text('Editar'));
    expect(edits, 1);
  });
}
