import 'package:coffee_shop/app/transitions/search_bar_rise_route.dart';
import 'package:coffee_shop/scenes/search/search_coordinator.dart';
import 'package:coffee_shop/scenes/search/search_server.dart';
import 'package:coffee_shop/scenes/search/search_view.dart';
import 'package:coffee_shop/scenes/search/search_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// 031 T006 (feito na onda 9, 009 T014): a barra da busca sobe ao topo em 380 ms (até 450,
/// SC-001), o campo recebe o foco no fim, voltar faz o caminho ao contrário e, com "reduzir
/// movimento", a troca é direta.
void main() {
  final navigator = GlobalKey<NavigatorState>();
  const barra = Rect.fromLTWH(16, 320, 360, 48);

  Future<void> abrirApp(WidgetTester tester, {bool reduzir = false}) => tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        navigatorKey: navigator,
        builder: (context, child) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduzir), child: child!),
        home: const Scaffold(body: Text('Home')),
      ));

  SearchView busca() => SearchView(
      viewModel: SearchViewModel(server: _Servidor(), coordinator: _Coordenador(), cartStore: CartStore()));

  bool campoComFoco(WidgetTester tester) => tester
      .widgetList<EditableText>(find.descendant(of: find.byType(SearchView), matching: find.byType(EditableText)))
      .any((e) => e.focusNode.hasPrimaryFocus);

  double deslocamento(WidgetTester tester) {
    final t = tester.widgetList<Transform>(
        find.ancestor(of: find.byType(SearchView), matching: find.byType(Transform)));
    return t.isEmpty ? 0 : t.first.transform.getTranslation().y;
  }

  testWidgets('sobe em 380 ms (≤ 450) e o campo recebe o foco só no fim', (tester) async {
    await abrirApp(tester);
    final rota = SearchBarRiseRoute<bool>(page: busca(), barRect: barra);
    expect(rota.transitionDuration, const Duration(milliseconds: 380));
    expect(rota.transitionDuration.inMilliseconds, lessThanOrEqualTo(450));
    expect(rota.reverseTransitionDuration, rota.transitionDuration);

    navigator.currentState!.push(rota);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 190));
    expect(deslocamento(tester), greaterThan(0), reason: 'no meio do caminho a barra ainda está abaixo do topo');
    expect(campoComFoco(tester), isFalse, reason: 'o teclado só abre quando a barra chega');

    await tester.pump(const Duration(milliseconds: 190));
    await tester.pump(const Duration(milliseconds: 16)); // um quadro de tolerância no marco
    expect(deslocamento(tester), 0);
    expect(campoComFoco(tester), isTrue, reason: 'marco keyboard (380 ms)');
    await tester.pumpAndSettle();
  });

  testWidgets('voltar faz o caminho ao contrário, no mesmo tempo', (tester) async {
    await abrirApp(tester);
    navigator.currentState!.push(SearchBarRiseRoute<bool>(page: busca(), barRect: barra));
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 190));
    expect(find.byType(SearchView), findsOneWidget);
    expect(deslocamento(tester), greaterThan(0), reason: 'descendo de volta ao lugar na Home');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byType(SearchView), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('com "reduzir movimento": 0 ms de movimento, a tela aparece inteira no primeiro quadro', (tester) async {
    await abrirApp(tester, reduzir: true);
    navigator.currentState!.push(SearchBarRiseRoute<bool>(page: busca(), barRect: barra));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(deslocamento(tester), 0);
    final opacidades = tester.widgetList<Opacity>(
        find.ancestor(of: find.byType(SearchView), matching: find.byType(Opacity)));
    expect(opacidades.where((o) => o.opacity < 1), isEmpty);
    await tester.pumpAndSettle();
  });
}

class _Servidor implements SearchServer {
  @override
  Future<ProductPage> search(String query, {int offset = 0}) async => const ProductPage(items: [], total: 0);
  @override
  Future<List<Product>> popular() async => [testProduct()];
  @override
  Future<List<String>> history() async => const [];
  @override
  Future<void> remember(String term) async {}
  @override
  Future<void> clearHistory() async {}
}

class _Coordenador implements SearchCoordinator {
  @override
  void back() {}
  @override
  void goToProductDetail(String productId) {}
  @override
  void goToCatalog() {}
  @override
  void showMessage(AppMessageViewModel message) {}
  @override
  void sessionExpired() {}
  @override
  void openCartPanel() {}
}
