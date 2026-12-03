import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final variants = <String, StateViewViewModel>{
    'loading': StateViewFactory.loading,
    'loading compacto': StateViewFactory.loadingCompact,
    'erro': StateViewFactory.error(message: 'Falhou.', onRetry: () {}),
    'não encontrado': StateViewFactory.notFound(onAction: () {}),
    'indisponível': StateViewFactory.unavailable(title: 'Caffe Mocha indisponível', onAction: () {}),
    'fora do ar': StateViewFactory.serverDown(onRetry: () {}),
    'sem internet': StateViewFactory.noInternet(onRetry: () {}),
  };

  for (final dark in [false, true]) {
    for (final entry in variants.entries) {
      testWidgets('${entry.key} (${dark ? 'escuro' : 'claro'})', (tester) async {
        await tester.pumpWidget(themed(StateViewComponent(viewModel: entry.value), dark: dark));
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
        expect(find.byType(StateAnimationView), findsOneWidget);
        if (entry.value.kind != StateViewKind.loading) {
          expect(find.byType(ActionButtonComponent), findsOneWidget, reason: 'ação principal');
        }
      });
    }
  }

  testWidgets('textos do sem internet não dizem que o servidor está desligado', (tester) async {
    await tester.pumpWidget(themed(StateViewComponent(viewModel: StateViewFactory.noInternet())));
    expect(find.textContaining('desligad'), findsNothing);
    expect(find.text('Sem conexão com a internet'), findsOneWidget);
  });

  group('recuperação animada', () {
    testWidgets('deu certo: recupera, o café passa e onRecovered é chamado', (tester) async {
      var recovered = 0;
      await tester.pumpWidget(themed(StateViewComponent(
        viewModel: StateViewFactory.serverDown(onAnimatedRetry: () async => true, onRecovered: () => recovered++),
      )));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      expect(recovered, 0, reason: 'só depois do café cobrir a tela');
      await tester.pump(const Duration(milliseconds: 1300)); // pass_starts
      await tester.pump(const Duration(milliseconds: 1000)); // café cobriu (950)
      expect(recovered, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(recovered, 1);
    });

    testWidgets('falhou: animação de falha, fica na tela e o botão volta', (tester) async {
      var recovered = 0;
      var calls = 0;
      await tester.pumpWidget(themed(StateViewComponent(
        viewModel: StateViewFactory.serverDown(
          onAnimatedRetry: () async {
            calls++;
            return false;
          },
          onRecovered: () => recovered++,
        ),
      )));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      // Toques repetidos durante a animação são ignorados.
      await tester.tap(find.text('Tentar novamente'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Tentar novamente'), warnIfMissed: false);
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 1)); // 900 ms de falha
      expect(recovered, 0);
      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      expect(calls, 2);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('sem internet: a rede volta, os arcos voltam e o café passa', (tester) async {
      var recovered = 0;
      Widget build(bool back) => themed(StateViewComponent(
            viewModel: StateViewFactory.noInternet(onRetry: () {}, networkRestored: back, onRecovered: () => recovered++),
          ));
      await tester.pumpWidget(build(false));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(build(true));
      await tester.pump(const Duration(milliseconds: 1250));
      await tester.pump(const Duration(milliseconds: 1000));
      expect(recovered, 1);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('reduzir movimento: recuperação vira troca direta', (tester) async {
      var recovered = 0;
      await tester.pumpWidget(themed(
        StateViewComponent(
          viewModel: StateViewFactory.error(message: 'x', onAnimatedRetry: () async => true, onRecovered: () => recovered++),
        ),
        reduceMotion: true,
      ));
      await tester.tap(find.text('Tentar novamente'));
      await tester.pump();
      await tester.pump();
      expect(recovered, 1);
    });
  });
}
