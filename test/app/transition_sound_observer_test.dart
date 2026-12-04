import 'package:coffee_shop/app/app_navigator.dart';
import 'package:coffee_shop/app/sound/transition_sound_observer.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Rec extends RuledSounds {
  final played = <String>[];
  bool on = true;
  @override
  bool get enabled => on;
  @override
  bool has(String id) => true;
  @override
  void play(String id, {required bool screen}) => played.add(id);
  @override
  void stop() {}
}

/// 013 T007: o observador toca `transition` uma vez por troca; rotas `silent:`, menus e a
/// primeira tela não tocam; "Sons do app" desligado e transições desligadas não tocam.
void main() {
  late _Rec rec;
  late GlobalKey<NavigatorState> nav;

  Future<void> pumpApp(WidgetTester tester) async {
    rec = _Rec();
    nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: nav,
      navigatorObservers: [TransitionSoundObserver(sounds: () => rec)],
      home: const Text('Início'),
    ));
  }

  Route<void> page(String name, {String? routeName}) =>
      MaterialPageRoute<void>(builder: (_) => Text(name), settings: RouteSettings(name: routeName));

  testWidgets('avançar, voltar e janela tocam uma vez cada; a primeira tela não', (tester) async {
    await pumpApp(tester);
    expect(rec.played, isEmpty);
    nav.currentState!.push(page('B'));
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    showDialog<void>(context: nav.currentContext!, builder: (_) => const Text('Janela'));
    await tester.pumpAndSettle();
    expect(rec.played, ['transition', 'transition', 'transition']);
  });

  testWidgets('rota silent: (resultado do pagamento, resetTo) não toca', (tester) async {
    await pumpApp(tester);
    nav.currentState!.push(page('Pago', routeName: '${AppNavigator.silentPrefix}screen'));
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(rec.played, isEmpty);
  });

  testWidgets('"Sons do app" desligado ou transições desligadas: nada toca', (tester) async {
    await pumpApp(tester);
    rec.on = false;
    nav.currentState!.push(page('B'));
    await tester.pumpAndSettle();
    rec.on = true;
    AppTransitions.enabled = false;
    addTearDown(() => AppTransitions.enabled = true);
    nav.currentState!.push(page('C'));
    await tester.pumpAndSettle();
    expect(rec.played, isEmpty);
    expect(find.text('C'), findsOneWidget, reason: 'desligar não quebra a navegação');
  });
}
