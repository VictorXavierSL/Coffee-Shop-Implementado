import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 006 T009 (feito na onda 9, 009 T014): o cartão do grão e a arte do saco.
void main() {
  testWidgets('nome, origem e torra na tela, com a arte do saco', (tester) async {
    await tester.pumpWidget(themed(BeanCardComponent(
        viewModel: BeanCardFactory.make(name: 'Arábica Cerrado Mineiro', origin: 'MG', roast: 'torra média'))));
    expect(find.text('Arábica Cerrado Mineiro'), findsOneWidget);
    expect(find.textContaining('MG'), findsOneWidget);
    expect(find.byType(BeanBagArt), findsOneWidget);
  });

  testWidgets('chave de arte desconhecida → arte padrão, sem quebrar', (tester) async {
    await tester.pumpWidget(themed(BeanCardComponent(
        viewModel: BeanCardFactory.make(name: 'Conilon', origin: 'RO', artKey: 'arte_que_nao_existe'))));
    expect(tester.takeException(), isNull);
    expect(BeanBagRegistry.of('arte_que_nao_existe'), BeanBagRegistry.of(BeanBagRegistry.defaultKey));
    expect(BeanBagRegistry.of(null), BeanBagRegistry.of(BeanBagRegistry.defaultKey));
  });
}
