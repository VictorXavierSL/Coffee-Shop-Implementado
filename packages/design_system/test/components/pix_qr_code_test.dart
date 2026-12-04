import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final rows = [for (var y = 0; y < 21; y++) List.generate(21, (x) => (x + y).isEven ? '1' : '0').join()];

  for (final dark in [false, true]) {
    testWidgets('PixQrCode desenha a matriz no fundo branco (tema ${dark ? 'escuro' : 'claro'})', (tester) async {
      await tester.pumpWidget(themed(
        Center(child: PixQrCodeComponent(viewModel: PixQrCodeFactory.awaiting(rows: rows, size: 200))),
        dark: dark,
      ));
      expect(find.bySemanticsLabel('QR Code do Pix'), findsOneWidget);
      final box = tester.widget<Container>(
          find.descendant(of: find.byType(PixQrCodeComponent), matching: find.byType(Container)));
      expect((box.decoration! as BoxDecoration).color, PixQrCodeComponent.light);
      expect(tester.getSize(find.byType(PixQrCodeComponent)), const Size(200, 200));
    });
  }

  testWidgets('PixQrCode inativo fica esmaecido e avisa que não vale mais', (tester) async {
    await tester.pumpWidget(themed(PixQrCodeComponent(viewModel: PixQrCodeFactory.inactive(rows: rows))));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, lessThan(1));
    expect(find.bySemanticsLabel('QR Code do Pix, não vale mais'), findsOneWidget);
  });
}
