import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 016 T013: barras cheias, atual e vazias; rótulo da etapa atual; enche sem erro.
void main() {
  test('5 barras com a atual na terceira', () {
    final vm = ProgressStepsFactory.make(
        labels: const ['Pedido confirmado', 'Preparação', 'Aguardando entregador', 'Saiu para entrega', 'Estamos na porta'],
        current: 2);
    expect([for (final s in vm.steps) s.state],
        [ProgressStepState.full, ProgressStepState.full, ProgressStepState.current, ProgressStepState.empty, ProgressStepState.empty]);
    expect(vm.currentLabel, 'Aguardando entregador');
    expect(ProgressStepsFactory.make(labels: const ['a', 'b', 'c'], current: 3).currentLabel, 'c');
  });

  testWidgets('desenha e anima até o fim', (tester) async {
    await tester.pumpWidget(themed(ProgressStepsComponent(
        viewModel: ProgressStepsFactory.make(labels: const ['Pedido confirmado', 'Preparação', 'Pronto para retirada'], current: 1))));
    await tester.pumpAndSettle();
    expect(find.text('Preparação'), findsOneWidget);
  });
}
