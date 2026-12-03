import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final cases = {
    PaymentOutcome.approved: ('Compra concluída!', 'Acompanhar pedido', 'Voltar ao cardápio'),
    PaymentOutcome.declined: ('Não foi possível realizar a transação', 'Tentar outra forma', 'Voltar ao cardápio'),
    PaymentOutcome.refunded: ('Não foi possível concluir o pedido. O valor foi estornado.', 'Voltar ao carrinho', 'Voltar ao cardápio'),
  };

  PaymentResultViewModel make(PaymentOutcome o, ValueChanged<String> exit) => switch (o) {
        PaymentOutcome.approved => PaymentResultFactory.approved(onExitTo: exit),
        PaymentOutcome.declined => PaymentResultFactory.declined(onExitTo: exit),
        PaymentOutcome.refunded => PaymentResultFactory.refunded(onExitTo: exit),
      };

  for (final entry in cases.entries) {
    testWidgets('${entry.key.name}: textos e botões certos', (tester) async {
      await tester.pumpWidget(themed(PaymentResultComponent(viewModel: make(entry.key, (_) {}))));
      await tester.pump(const Duration(milliseconds: 2400));
      expect(find.text(entry.value.$1), findsOneWidget);
      expect(find.text(entry.value.$2), findsOneWidget);
      expect(find.text(entry.value.$3), findsOneWidget);
    });
  }

  testWidgets('nada clicável antes de a tela ficar coberta', (tester) async {
    final exits = <String>[];
    await tester.pumpWidget(themed(PaymentResultComponent(viewModel: make(PaymentOutcome.approved, exits.add))));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Acompanhar pedido'), warnIfMissed: false);
    await tester.pump(const Duration(seconds: 2));
    expect(exits, isEmpty);
  });

  testWidgets('não avança sozinho; o destino só é chamado depois da saída', (tester) async {
    final exits = <String>[];
    await tester.pumpWidget(themed(PaymentResultComponent(viewModel: make(PaymentOutcome.approved, exits.add))));
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(seconds: 10));
    expect(exits, isEmpty, reason: 'nunca avança sozinho');
    await tester.tap(find.text('Acompanhar pedido'));
    await tester.pump(); // a saída começa a contar neste quadro
    await tester.pump(const Duration(milliseconds: 400));
    expect(exits, isEmpty, reason: 'ainda saindo');
    await tester.pump(const Duration(milliseconds: 500));
    expect(exits, [PaymentDestination.tracking]);
  });

  testWidgets('recusado: "Tentar outra forma" leva ao outro pagamento', (tester) async {
    final exits = <String>[];
    await tester.pumpWidget(themed(PaymentResultComponent(viewModel: make(PaymentOutcome.declined, exits.add))));
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.tap(find.text('Tentar outra forma'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(exits, [PaymentDestination.otherPayment]);
  });
}
