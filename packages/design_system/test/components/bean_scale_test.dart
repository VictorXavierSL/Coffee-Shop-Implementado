import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 006 T009 (feito na onda 9, 009 T014): a escala sensorial em grãos.
void main() {
  Future<List<BeanFill>> graos(WidgetTester tester, double valor) async {
    await tester.pumpWidget(themed(BeanScaleComponent(viewModel: BeanScaleFactory.index(label: 'Acidez', value: valor))));
    return [for (final g in tester.widgetList<BeanGlyph>(find.byType(BeanGlyph))) g.fill];
  }

  testWidgets('0 → 5 grãos claros', (tester) async {
    expect(await graos(tester, 0), List.filled(5, BeanFill.empty));
    expect(find.text('0,0'), findsOneWidget);
  });

  testWidgets('3,5 → 3 escuros, 1 pela metade e 1 claro', (tester) async {
    expect(await graos(tester, 3.5), [BeanFill.full, BeanFill.full, BeanFill.full, BeanFill.half, BeanFill.empty]);
    expect(find.text('3,5'), findsOneWidget);
    expect(find.bySemanticsLabel('Acidez: 3,5 de 5'), findsOneWidget);
  });

  testWidgets('5 → 5 escuros; valor quebrado arredonda ao meio grão', (tester) async {
    expect(await graos(tester, 5), List.filled(5, BeanFill.full));
    expect(BeanScaleFactory.index(label: 'Corpo', value: 2.2).value, 2.0);
    expect(BeanScaleFactory.index(label: 'Corpo', value: 2.3).value, 2.5);
  });
}
