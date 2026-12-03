import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// US5 / SC-002: trocar a animação de um id muda a tela sem mexer no componente.
void main() {
  tearDown(StateAnimationRegistry.instance.resetToDefaults);

  testWidgets('outro builder para coffee_spilled aparece no StateView de erro', (tester) async {
    StateAnimationRegistry.instance.register(
      StateAnimationId.coffeeSpilled,
      (context, ms) => const Text('animação profissional'),
    );
    await tester.pumpWidget(themed(StateViewComponent(viewModel: StateViewFactory.error(message: 'Falhou.'))));
    expect(find.text('animação profissional'), findsOneWidget);
  });
}
