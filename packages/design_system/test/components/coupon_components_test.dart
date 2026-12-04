import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 022-A T009/T017: card de promoção e folha de cupons.
void main() {
  testWidgets('PromotionCard: "Salvar cupom" vira "Salvo"; "Ver cafés" só com participantes', (tester) async {
    var saved = 0;
    await tester.pumpWidget(themed(SingleChildScrollView(child: PromotionCardComponent(
      viewModel: PromotionCardFactory.make(
        tag: 'Promo',
        title: 'Leve 2, pague 1',
        rule: '50% no Caffe Mocha',
        endsAt: DateTime.utc(2027, 1, 1, 2),
        couponCode: 'LEVE2',
        isSaved: false,
        hasProducts: true,
        onSave: () => saved++,
      ),
    ))));
    expect(find.text('Válido até 31/12'), findsOneWidget);
    expect(find.text('Ver cafés'), findsOneWidget);
    await tester.tap(find.text('Salvar cupom'));
    expect(saved, 1);
    final done = PromotionCardFactory.make(
        tag: 'Cupom', title: 'x', rule: 'y', endsAt: null, couponCode: 'CAFE10', isSaved: true);
    expect((done.saveButton.label, done.saveButton.isEnabled, done.productsButton), ('Salvo', false, null));
  });

  testWidgets('CouponSheet: "Vence hoje", aplicado sem "Usar" e "Usar" devolve o código', (tester) async {
    String? used;
    await tester.pumpWidget(themed(SingleChildScrollView(child: CouponSheetComponent(
      viewModel: CouponSheetFactory.make(
        now: DateTime.utc(2026, 12, 3, 15),
        coupons: [
          (code: 'BEMVINDO10', rule: '10%', expiresAt: DateTime.utc(2026, 12, 4, 2)),
          (code: 'LEVE2', rule: '50%', expiresAt: DateTime.utc(2027, 1, 5, 12)),
          (code: 'CAFE10', rule: '10%', expiresAt: DateTime.utc(2027, 1, 5, 12)),
        ],
        appliedCode: 'CAFE10',
        onCodeChanged: (_) {},
        onApply: () {},
        onUse: (c) => used = c,
      ),
    ))));
    expect(find.text('Vence hoje'), findsOneWidget);
    expect(find.text('Aplicado'), findsOneWidget);
    await tester.tap(find.text('Usar').last);
    expect(used, 'LEVE2');
    final empty = CouponSheetFactory.make(
        now: DateTime.utc(2026), coupons: const [], onCodeChanged: (_) {}, onApply: null, onUse: (_) {});
    expect(empty.applyButton.isEnabled, isFalse);
    expect(empty.items, isEmpty);
  });
}
