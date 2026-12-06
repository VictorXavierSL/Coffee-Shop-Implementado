import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 006 T016 (feito na onda 9, 009 T014): resumo das notas e linha da avaliação. Texto malicioso
/// aparece literalmente, como texto (nunca vira marcação).
void main() {
  testWidgets('sem avaliações: "Ainda sem avaliações"', (tester) async {
    await tester.pumpWidget(themed(RatingSummaryComponent(viewModel: RatingSummaryFactory.make(average: 0, count: 0))));
    expect(find.text('Ainda sem avaliações'), findsOneWidget);
  });

  testWidgets('média com vírgula e o total no singular e no plural', (tester) async {
    await tester.pumpWidget(themed(Column(children: [
      RatingSummaryComponent(viewModel: RatingSummaryFactory.make(average: 4.8, count: 1)),
      RatingSummaryComponent(viewModel: RatingSummaryFactory.make(average: 4.25, count: 12)),
    ])));
    expect(find.text('4,8'), findsOneWidget);
    expect(find.text('1 avaliação'), findsOneWidget);
    expect(find.text('12 avaliações'), findsOneWidget);
  });

  testWidgets('<script> e quebras de linha aparecem literalmente no comentário e no nome', (tester) async {
    const comentario = '<script>alert(1)</script>\nlinha 2\r\nlinha 3';
    const nome = '<b>Carla</b> M.';
    await tester.pumpWidget(themed(ReviewTileComponent(
        viewModel: ReviewTileFactory.make(authorName: nome, rating: 4, dateLabel: '12/11/2026', comment: comentario))));
    expect(find.text(comentario), findsOneWidget);
    expect(find.text(nome), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('comentário só com espaços vira "sem comentário"; nota fora de 1–5 é limitada', () {
    expect(ReviewTileFactory.make(authorName: 'Ana S.', rating: 9, dateLabel: 'hoje', comment: '   ').comment, isNull);
    expect(ReviewTileFactory.make(authorName: 'Ana S.', rating: 9, dateLabel: 'hoje').rating, 5);
    expect(ReviewTileFactory.make(authorName: 'Ana S.', rating: 0, dateLabel: 'hoje').rating, 1);
  });
}
