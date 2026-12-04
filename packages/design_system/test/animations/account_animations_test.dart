import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 030 T005: as duas animações de conta têm desenho próprio e o quadro final monta nos dois temas.
void main() {
  for (final id in [StateAnimationId.accountReview, StateAnimationId.accountReviewRetry, StateAnimationId.accountBlocked]) {
    for (final dark in [false, true]) {
      testWidgets('${id.key} monta no quadro final (${dark ? 'escuro' : 'claro'})', (tester) async {
        expect(StateAnimationRegistry.instance.hasBuilder(id), isTrue);
        final builder = StateAnimationRegistry.instance.resolve(id);
        await tester.pumpWidget(themed(
          SizedBox(width: 160, height: 160, child: Builder(builder: (c) => builder(c, id.timeline.durationMs.toDouble()))),
          dark: dark,
        ));
        expect(tester.takeException(), isNull);
        expect(find.byType(CustomPaint), findsWidgets);
      });
    }
  }
}
