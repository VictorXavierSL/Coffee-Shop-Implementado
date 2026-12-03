import 'package:design_system/design_system.dart';
import 'package:design_system/src/animations/common/drawing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Padrão visual da prévia 04 (`/visual-nao-implementado-04`), decidido em 2026-12-02.
void main() {
  group('keyframes (como o @keyframes do CSS)', () {
    const frames = [(0.0, 0.0), (1000.0, 46.0), (1300.0, 40.0)];

    test('antes do primeiro e depois do último ficam nas pontas', () {
      expect(StateDrawing.keyframes(-5, frames), 0);
      expect(StateDrawing.keyframes(5000, frames), 40);
    });

    test('interpola cada trecho, com a curva por trecho', () {
      expect(StateDrawing.keyframes(500, frames), closeTo(23, 0.001));
      expect(StateDrawing.keyframes(1150, frames), closeTo(43, 0.001));
      expect(StateDrawing.keyframes(500, frames, Curves.easeIn), lessThan(23));
    });
  });

  group('cenas de estado', () {
    Color? sceneColor(WidgetTester tester) {
      final boxes = tester.widgetList<DecoratedBox>(find.descendant(
        of: find.byType(StateViewComponent),
        matching: find.byType(DecoratedBox),
      ));
      for (final box in boxes) {
        final d = box.decoration;
        if (d is BoxDecoration && (d.gradient != null || d.color == AppSceneColorValues.stageSolid)) {
          return d.color ?? (d.gradient! as LinearGradient).colors.first;
        }
      }
      return null;
    }

    testWidgets('fora do ar: fundo liso escuro', (tester) async {
      await tester.pumpWidget(themed(StateViewComponent(viewModel: StateViewFactory.serverDown(onRetry: () {})), reduceMotion: true));
      expect(sceneColor(tester), AppSceneColorValues.stageSolid);
    });

    testWidgets('sem internet: palco em gradiente e botão de contorno claro', (tester) async {
      await tester.pumpWidget(themed(StateViewComponent(viewModel: StateViewFactory.noInternet(onRetry: () {})), reduceMotion: true));
      expect(sceneColor(tester), AppSceneColorValues.stageStart);
      final button = tester.widget<ActionButtonComponent>(find.byType(ActionButtonComponent));
      expect(button.viewModel.style, ActionButtonStyle.glass);
      expect(button.viewModel.expand, isFalse);
    });

    testWidgets('loading em tela inteira: palco escuro; compacto: sem palco', (tester) async {
      await tester.pumpWidget(themed(StateViewComponent(viewModel: StateViewFactory.loadingWith('Preparando seu café…'))));
      expect(sceneColor(tester), AppSceneColorValues.stageStart);
      await tester.pumpWidget(themed(const StateViewComponent(viewModel: StateViewFactory.loadingCompact)));
      expect(sceneColor(tester), isNull);
    });

    testWidgets('erro: fundo do tema e botão principal do tamanho do texto', (tester) async {
      await tester.pumpWidget(themed(StateViewComponent(viewModel: StateViewFactory.error(message: 'x', onRetry: () {})), reduceMotion: true));
      expect(sceneColor(tester), isNull);
      final button = tester.widget<ActionButtonComponent>(find.byType(ActionButtonComponent));
      expect(button.viewModel.style, ActionButtonStyle.primary);
      expect(button.viewModel.expand, isFalse);
    });
  });

  group('resultado do pagamento', () {
    List<ActionButtonStyle> styles(WidgetTester tester) =>
        tester.widgetList<ActionButtonComponent>(find.byType(ActionButtonComponent)).map((b) => b.viewModel.style).toList();

    testWidgets('aprovado: botão de leite e botão de contorno', (tester) async {
      await tester.pumpWidget(themed(PaymentResultComponent(viewModel: PaymentResultFactory.approved(onExitTo: (_) {})), reduceMotion: true));
      await tester.pump();
      expect(styles(tester), [ActionButtonStyle.milk, ActionButtonStyle.glass]);
    });

    testWidgets('recusado: leite com texto vermelho', (tester) async {
      await tester.pumpWidget(themed(PaymentResultComponent(viewModel: PaymentResultFactory.declined(onExitTo: (_) {})), reduceMotion: true));
      await tester.pump();
      expect(styles(tester), [ActionButtonStyle.milkOnSmoke, ActionButtonStyle.glass]);
    });
  });

  test('cores de feedback da prévia', () {
    expect(AppColorTokens.light.success, const Color(0xFF2E9E6A));
    expect(AppColorTokens.light.danger, const Color(0xFFD6453D));
  });
}
