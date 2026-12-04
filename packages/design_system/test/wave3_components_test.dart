import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Onda 3: só confere que os componentes novos montam sem quebrar (testes robustos na onda 7).
void main() {
  test('search_bar_rise: 380 ms, marcos lift 0, arrive 380, keyboard 380', () {
    final t = StateAnimationId.searchBarRise.timeline;
    expect(t.durationMs, 380);
    expect([t.msOf('lift'), t.msOf('arrive'), t.msOf('keyboard')], [0, 380, 380]);
    expect(StateAnimationId.searchBarRise.isNavigation, isTrue);
  });

  test('escala arredonda ao meio grão e o resumo vazio tem o texto certo', () {
    expect(BeanScaleFactory.index(label: 'Acidez', value: 3.3).value, 3.5);
    expect(RatingSummaryFactory.make(average: 4, count: 0).countLabel, 'Ainda sem avaliações');
    expect(BeanBagRegistry.of('desconhecida'), BeanBagRegistry.of(BeanBagRegistry.defaultKey));
  });

  for (final dark in [false, true]) {
    testWidgets('componentes da onda 3 montam (${dark ? 'escuro' : 'claro'})', (tester) async {
      await tester.pumpWidget(themed(
        SingleChildScrollView(
          child: Column(
            children: [
              BeanCardComponent(viewModel: BeanCardFactory.make(name: 'Bourbon', origin: 'MG', roast: 'torra média')),
              BeanScaleComponent(viewModel: BeanScaleFactory.index(label: 'Doçura', value: 2.5)),
              SelectableChipComponent(
                  viewModel: SelectableChipFactory.size(label: 'M', caption: '250 ml', isSelected: true)),
              RatingSummaryComponent(viewModel: RatingSummaryFactory.make(average: 4.8, count: 4)),
              ReviewTileComponent(
                viewModel: ReviewTileFactory.make(
                    authorName: 'Carla M.', rating: 5, dateLabel: '12/11/2026', comment: '<script>alert(1)</script>'),
              ),
              ProductListTileComponent(
                viewModel: ProductListTileFactory.make(
                    title: 'Mocha', subtitle: 'Leite', priceLabel: r'R$ 4,53', isFavorite: true, onAdd: () {}),
              ),
              ProductListTileComponent(viewModel: ProductListTileFactory.unavailable(title: 'Latte', subtitle: 'x')),
              SearchBarComponent(viewModel: SearchBarFactory.homeTrigger(onTap: () {})),
              SearchBarComponent(viewModel: SearchBarFactory.active(initialValue: 'mocha', autofocus: false)),
              SearchHistoryListComponent(
                  viewModel: SearchHistoryListFactory.recent(entries: const ['mocha'], onClear: () {})),
              BottomNavBarComponent(viewModel: BottomNavBarFactory.coffeeShop(selected: CoffeeTab.catalog)),
            ],
          ),
        ),
        dark: dark,
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('<script>alert(1)</script>'), findsOneWidget);
      expect(find.text('250 ml'), findsOneWidget);
    });
  }

  testWidgets('popup da indicação monta com os dois botões', (tester) async {
    await tester.pumpWidget(themed(RecommendationDialogComponent(
      viewModel: RecommendationDialogFactory.make(productName: 'Panna', basedOn: 'Americano', relation: 'category'),
    )));
    expect(find.text('INDICAÇÃO DO DIA'), findsOneWidget);
    expect(find.text('Ver café'), findsOneWidget);
    expect(find.text('Agora não'), findsOneWidget);
  });
}
