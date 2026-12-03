import 'package:coffee_shop/app/app_dependencies.dart';
import 'package:coffee_shop/app/app_navigator.dart';
import 'package:coffee_shop/scenes/catalog/catalog_view.dart';
import 'package:coffee_shop/scenes/favorites/favorites_view.dart';
import 'package:coffee_shop/scenes/home/home_factory.dart';
import 'package:coffee_shop/scenes/order/order_coordinator.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fluxo da barra inferior com o app de verdade sobre o simulador: Início, Catálogo, Favoritos,
/// Sacola e o "Voltar ao cardápio" do resultado do pagamento.
void main() {
  setUpAll(() {
    AppDependencies.simulate = true;
    // Sem o popup da indicação do dia (sorteio).
    AppDependencies.instance.recommendationLottery.drawn = true;
  });

  /// Avança o relógio sem esperar as animações em laço (café fumegante) pararem.
  Future<void> settle(WidgetTester tester, [int seconds = 3]) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// O simulador espera com o relógio do teste: avança o relógio até a chamada terminar.
  Future<T> wait<T>(WidgetTester tester, Future<T> future) async {
    var done = false;
    late T value;
    future.then((v) {
      value = v;
      done = true;
    });
    for (var i = 0; i < 100 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(done, isTrue, reason: 'a chamada ao simulador não terminou');
    return value;
  }

  Future<void> openHome(WidgetTester tester) async {
    // Tela de celular (430 x 932).
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = AppDependencies.instance;
    await wait(tester, deps.authRepository.login(identifier: 'ana@coffee.dev', password: '123456'));
    await tester.pumpWidget(MaterialApp(
      navigatorKey: AppNavigator.navigatorKey,
      theme: AppTheme.light(),
      home: HomeFactory.make(),
    ));
    await settle(tester);
  }

  /// Opacidade final do widget (produto das opacidades acima dele).
  double opacity(WidgetTester tester, Finder f) {
    var o = 1.0;
    for (final w in tester.widgetList(
        find.ancestor(of: f.first, matching: find.byWidgetPredicate((w) => w is Opacity || w is FadeTransition)))) {
      o *= w is Opacity ? w.opacity : (w as FadeTransition).opacity.value;
    }
    return o;
  }

  /// Aba visível: recebe toques e aparece por inteiro.
  bool visible(WidgetTester tester, Finder f) => f.hitTestable().evaluate().isNotEmpty && opacity(tester, f) == 1;

  /// Aba escondida: some de verdade (não fica desenhada por cima da outra).
  void expectHidden(WidgetTester tester, Type view) {
    final f = find.byType(view);
    if (f.evaluate().isEmpty) return;
    expect(opacity(tester, f), 0, reason: '$view continua desenhada por cima');
  }

  Finder navItem(String label) =>
      find.descendant(of: find.byType(BottomNavBarComponent), matching: find.bySemanticsLabel(label));

  testWidgets('Início ↔ Catálogo ↔ Favoritos pela barra: a aba deixada some de verdade', (tester) async {
    await openHome(tester);
    expect(visible(tester, find.text('Ver todos')), isTrue);

    // Home → Catálogo → Início (o caso relatado: o Catálogo ficava por cima).
    await tester.tap(navItem('Catálogo'));
    await settle(tester);
    expect(visible(tester, find.text('Ver todos')), isFalse);
    await tester.tap(navItem('Início'));
    await settle(tester);
    expect(visible(tester, find.text('Ver todos')), isTrue, reason: 'Início pela barra deve voltar à Home');
    expectHidden(tester, CatalogView);

    // Início → Favoritos → Catálogo → Favoritos → Início, voltando a abas anteriores.
    await tester.tap(navItem('Favoritos'));
    await settle(tester);
    expectHidden(tester, CatalogView);
    await tester.tap(navItem('Catálogo'));
    await settle(tester);
    expectHidden(tester, FavoritesView);
    await tester.tap(navItem('Favoritos'));
    await settle(tester);
    expectHidden(tester, CatalogView);
    await tester.tap(navItem('Início'));
    await settle(tester);
    expect(visible(tester, find.text('Ver todos')), isTrue);
    expectHidden(tester, CatalogView);
    expectHidden(tester, FavoritesView);
  });

  testWidgets('Favoritos vazio: "Ver cardápio" volta ao Início', (tester) async {
    await openHome(tester);
    final favorites = AppDependencies.instance.favoritesStore;
    await tester.tap(navItem('Favoritos'));
    await settle(tester);
    for (final id in [...favorites.ids]) {
      await wait(tester, favorites.toggle(id));
    }
    await settle(tester);
    expect(visible(tester, find.text('Nenhum favorito')), isTrue);
    await tester.tap(find.text('Ver cardápio').hitTestable());
    await settle(tester);
    expect(visible(tester, find.text('Ver todos')), isTrue);
  });

  testWidgets('Sacola a partir de Favoritos: voltar fica em Favoritos; "Voltar ao cardápio" vai ao Início',
      (tester) async {
    await openHome(tester);
    await tester.tap(navItem('Favoritos'));
    await settle(tester);
    await tester.tap(navItem('Sacola'));
    await settle(tester);
    expect(find.text('Pedido'), findsWidgets);

    // "Voltar ao cardápio" do resultado do pagamento.
    DefaultOrderCoordinator().backToMenu();
    await settle(tester);
    expect(find.text('Pedido'), findsNothing);
    // A pilha volta a ter só a Home (as telas abertas por cima foram fechadas).
    expect(AppNavigator.navigatorKey.currentState!.canPop(), isFalse);
    expect(visible(tester, find.text('Ver todos')), isTrue, reason: '"Voltar ao cardápio" deve mostrar a Home');
  });
}
