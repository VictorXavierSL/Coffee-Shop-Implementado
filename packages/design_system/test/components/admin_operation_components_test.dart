import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 025 T009: linha do produto, preço e custo, fila de revisão e compatibilidade do cupom.
void main() {
  testWidgets('produto: selo da situação, preços e aviso de prejuízo; toque abre', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(AdminProductTileComponent(
      viewModel: AdminProductTileFactory.make(
        name: 'Caffe Mocha',
        category: 'Clássicos',
        prices: const ['P R\$ 12,90', 'M R\$ 14,90'],
        status: AdminProductTileStatus.unavailable,
        hasLoss: true,
        onTap: () => taps++,
      ),
    )));
    expect(find.text('Indisponível'), findsOneWidget);
    expect(find.text('P R\$ 12,90 · M R\$ 14,90'), findsOneWidget);
    expect(find.text(AdminProductTileFactory.lossText), findsOneWidget);
    await tester.tap(find.byType(AdminProductTileComponent));
    expect(taps, 1);
  });

  test('preço e custo: margem e prejuízo calculados; tamanho desligado não avisa', () {
    final ok = PriceCostRowFactory.make(title: 'M · 250 ml', price: '14,90', cost: '5,20');
    expect(ok.marginLabel, 'Margem: R\$ 9,70');
    expect(ok.lossWarning, isNull);

    final loss = PriceCostRowFactory.make(title: 'G · 350 ml', price: '10,00', cost: '11,20');
    expect(loss.marginLabel, 'Margem: -R\$ 1,20');
    expect(loss.lossWarning, PriceCostRowFactory.lossText);

    final off = PriceCostRowFactory.make(title: 'P', price: '10,00', cost: '11,20', included: false, onIncludedChanged: (_) {});
    expect(off.lossWarning, isNull);
    expect(off.price.isEnabled, isFalse);

    expect(PriceCostRowFactory.parse('12.90'), 12.9);
    expect(PriceCostRowFactory.parse('1,2,3'), isNull);
    expect(PriceCostRowFactory.parse(''), isNull);
  });

  testWidgets('preço e custo desenha os dois campos e o aviso, no tema escuro', (tester) async {
    await tester.pumpWidget(themed(
      PriceCostRowComponent(viewModel: PriceCostRowFactory.make(title: 'G · 350 ml', price: '10,00', cost: '11,20')),
      dark: true,
    ));
    expect(find.text('Preço'), findsOneWidget);
    expect(find.text('Custo'), findsOneWidget);
    expect(find.text(PriceCostRowFactory.lossText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fila de revisão: motivo traduzido e tempo na fila', (tester) async {
    await tester.pumpWidget(themed(ReviewQueueTileComponent(
      viewModel: ReviewQueueTileFactory.make(
        reason: 'divergence',
        orderLabel: 'Pedido 1003',
        customer: 'Ana',
        total: 'R\$ 32,80',
        waiting: const Duration(minutes: 75),
        onTap: () {},
      ),
    )));
    expect(find.text('Divergência'), findsOneWidget);
    expect(find.text('Na fila há 1 h 15 min'), findsOneWidget);
    expect(find.text('Pedido 1003 · Ana'), findsOneWidget);
  });

  testWidgets('compatibilidade: resumo por "e", toque marca e travado não responde', (tester) async {
    final toggled = <String>[];
    CompatibilityPickerViewModel make({bool locked = false, bool selected = true}) => CompatibilityPickerFactory.make(
          locked: locked,
          groups: [
            CompatibilityGroup(
                title: 'Tipos',
                options: [CompatibilityOption(id: 'cat_cold', label: 'Gelados', isSelected: selected)],
                onToggle: toggled.add),
            CompatibilityGroup(
                title: 'Tamanhos',
                options: [CompatibilityOption(id: 'L', label: 'G', isSelected: selected)],
                onToggle: toggled.add),
          ],
        );

    expect(make(selected: false).summary, 'Sem restrição: vale para todos os cafés.');
    expect(make().summary, 'Vale quando o item atende a tipos: Gelados e tamanhos: G.');

    await tester.pumpWidget(themed(CompatibilityPickerComponent(viewModel: make(selected: false))));
    await tester.tap(find.text('Gelados'));
    expect(toggled, ['cat_cold']);

    await tester.pumpWidget(themed(CompatibilityPickerComponent(viewModel: make(locked: true))));
    expect(find.text(CompatibilityPickerFactory.lockedText), findsOneWidget);
    await tester.tap(find.text('G'));
    expect(toggled, ['cat_cold']);
  });
}
