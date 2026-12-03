import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 011-A: o cartão toma forma com o que foi digitado; o resto em "•".
void main() {
  test('número parcial em grupos de 4 com "•"; vazios viram NOME IMPRESSO e MM/AA', () {
    final vm = CardPreviewFactory.make(brand: 'visa', brandLabel: 'Visa', digits: '424242', holder: '', expiry: '');
    expect(vm.numberLabel, '4242 42•• •••• ••••');
    expect((vm.holderLabel, vm.expiryLabel), ('NOME IMPRESSO', 'MM/AA'));
    final amex = CardPreviewFactory.make(
        brand: 'other', brandLabel: 'Cartão', digits: '3782822463100051234', holder: 'ana', expiry: '12/30');
    expect(amex.numberLabel, '3782 8224 6310 0051 234');
    expect(amex.holderLabel, 'ANA');
  });

  testWidgets('desenha nos dois temas', (tester) async {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          body: CardPreviewComponent(
            viewModel: CardPreviewFactory.make(
                brand: 'elo', brandLabel: 'Elo', digits: '6362970000457013', holder: 'Caio', expiry: '08/29'),
          ),
        ),
      ));
      expect(find.text('6362 9700 0045 7013'), findsOneWidget);
      expect(find.text('Elo'), findsOneWidget);
    }
  });
}
