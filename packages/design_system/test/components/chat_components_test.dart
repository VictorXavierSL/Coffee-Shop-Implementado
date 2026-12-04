import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 029 T006: balão como texto puro, campo com contador N/250 e respostas rápidas.
void main() {
  testWidgets('balão: texto e link como texto; "Não enviada" com "Tentar de novo"', (tester) async {
    var retried = 0;
    await tester.pumpWidget(themed(Column(children: [
      ChatBubbleComponent(
          viewModel: ChatBubbleFactory.make(body: '<script>alert(1)</script> javascript:x', time: '14:32', mine: false, authorName: 'Carlos')),
      ChatBubbleComponent(
          viewModel: ChatBubbleFactory.make(
              body: 'Portão azul', time: '14:33', mine: true, status: ChatBubbleStatus.failed, onRetry: () => retried++)),
    ])));
    expect(find.text('<script>alert(1)</script> javascript:x'), findsOneWidget);
    expect(find.text('Não enviada'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));
    expect(retried, 1);
  });

  testWidgets('campo: contador, envia e limpa; acima de 250 não envia; desativado mostra o aviso', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(themed(ChatComposerComponent(viewModel: ChatComposerFactory.make(onSend: sent.add))));
    await tester.enterText(find.byType(TextField), 'Oi');
    await tester.pump();
    expect(find.text('2/250'), findsOneWidget);
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();
    expect(sent, ['Oi']);
    await tester.enterText(find.byType(TextField), 'a' * 251);
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    expect(sent, ['Oi']);

    await tester.pumpWidget(themed(
        ChatComposerComponent(viewModel: ChatComposerFactory.make(onSend: sent.add, disabledText: 'Conversa encerrada'))));
    expect(find.text('Conversa encerrada'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('respostas rápidas: um toque devolve o texto; tema escuro', (tester) async {
    final picked = <String>[];
    await tester.pumpWidget(themed(
      QuickRepliesComponent(viewModel: QuickRepliesFactory.make(replies: const ['Cheguei', 'Pode descer?'], onSelected: picked.add)),
      dark: true,
    ));
    await tester.tap(find.text('Pode descer?'));
    expect(picked, ['Pode descer?']);
  });
}
