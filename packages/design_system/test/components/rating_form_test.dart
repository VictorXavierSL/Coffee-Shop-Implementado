import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 019 T009: contador como o cliente vê, botão só com nota, toque nas estrelas e no texto.
void main() {
  test('contador conta emoji composto como 1; acima do limite não envia', () {
    final vm = RatingFormFactory.make(title: 'Caffe Mocha', rating: 4, comment: '👨‍👩‍👧' * 3, onSubmit: () {});
    expect((vm.counterLabel, vm.canSubmit), ('3/250', true));
    expect(RatingFormFactory.make(title: 'x', rating: 0, onSubmit: () {}).canSubmit, isFalse);
    expect(RatingFormFactory.make(title: 'x', rating: 5, comment: 'a' * 251, onSubmit: () {}).overLimit, isTrue);
  });

  testWidgets('estrelas e comentário voltam para a cena; selo no ReviewTile', (tester) async {
    int? rating;
    String? text;
    await tester.pumpWidget(themed(SingleChildScrollView(
      child: Column(children: [
        RatingFormComponent(
          viewModel: RatingFormFactory.make(
            title: 'Como foi o pedido?',
            onRatingChanged: (v) => rating = v,
            onCommentChanged: (v) => text = v,
            onSubmit: () {},
          ),
        ),
        ReviewTileComponent(
          viewModel: ReviewTileFactory.make(authorName: 'Ana S.', rating: 5, dateLabel: '03/12/2026', verifiedPurchase: true),
        ),
      ]),
    )));
    await tester.tap(find.byKey(const ValueKey('rating_star_4')));
    await tester.enterText(find.byKey(const ValueKey('rating_comment')), '<b>bom</b>');
    expect((rating, text), (4, '<b>bom</b>'));
    expect(find.text('0/250'), findsOneWidget);
    expect(find.text('Comprou este café'), findsOneWidget);
  });
}
