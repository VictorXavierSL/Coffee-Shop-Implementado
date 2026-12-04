import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 010 T008: caneca do perfil, linha do histórico e atalho.
void main() {
  testWidgets('caneca sem foto mostra as iniciais; toque chama a edição', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(ProfileMugComponent(
      viewModel: ProfileMugFactory.make(name: 'Ana Souza', onTap: () => taps++),
    )));
    expect(find.text('AS'), findsOneWidget);
    expect(find.bySemanticsLabel('Foto de Ana Souza na caneca'), findsOneWidget);
    await tester.tap(find.byType(ProfileMugComponent));
    expect(taps, 1);
  });

  testWidgets('foto que falha cai nas iniciais, sem erro', (tester) async {
    await tester.pumpWidget(themed(ProfileMugComponent(
      viewModel: ProfileMugFactory.make(name: 'Bia Google', image: MemoryImage(Uint8List.fromList([1, 2, 3]))),
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('BG'), findsOneWidget);
  });

  testWidgets('cartão salvo: bandeira, 4 últimos, nome e a lixeira', (tester) async {
    var removed = 0;
    await tester.pumpWidget(themed(SavedCardTileComponent(
      viewModel: SavedCardTileFactory.make(
          brandLabel: 'Visa', last4: '4242', holderName: 'Ana Souza', expiry: '12/30', onRemove: () => removed++),
    )));
    expect(find.text('Visa •••• 4242'), findsOneWidget);
    expect(find.text('ANA SOUZA · 12/30'), findsOneWidget);
    expect(find.bySemanticsLabel('Remover Visa •••• 4242'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('saved_card_remove')));
    expect(removed, 1);
  });

  testWidgets('cupom: disponível com "Vence hoje" e "Usar"; usado esmaecido sem botão', (tester) async {
    var used = 0;
    await tester.pumpWidget(themed(Column(children: [
      CouponTileComponent(
          viewModel: CouponTileFactory.available(
              code: 'BEMVINDO10', rule: '10% no pedido', dateLabel: 'Válido até 31/12', expiresToday: true, onUse: () => used++)),
      CouponTileComponent(
          viewModel: CouponTileFactory.past(code: 'CAFE5', rule: r'R$ 5 de desconto', dateLabel: 'Usado em 03/12')),
    ])));
    expect(find.text('Vence hoje'), findsOneWidget);
    expect(find.text('Usar'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('coupon_use_BEMVINDO10')));
    expect(used, 1);
  });

  testWidgets('linha do histórico e atalhos, com textos literais', (tester) async {
    var opened = 0;
    var left = 0;
    await tester.pumpWidget(themed(Column(children: [
      OrderHistoryTileComponent(
        viewModel: OrderHistoryTileFactory.make(
          number: '1001',
          dateLabel: '03/12/2026',
          itemsLabel: '<b>Caffe Mocha</b> M ×2 + 1 item',
          totalLabel: r'R$ 25,90',
          statusLabel: 'Entregue',
          tone: OrderStatusTone.ok,
          onTap: () => opened++,
        ),
      ),
      ShortcutRowComponent(viewModel: ShortcutRowFactory.make(icon: Icons.dark_mode_outlined, label: 'Tema escuro', trailing: 'Ligado')),
      ShortcutRowComponent(
          viewModel: ShortcutRowFactory.make(icon: Icons.logout, label: 'Sair', destructive: true, onTap: () => left++)),
    ])));
    expect(find.text('Pedido 1001 · 03/12/2026'), findsOneWidget);
    expect(find.text('<b>Caffe Mocha</b> M ×2 + 1 item'), findsOneWidget);
    expect(find.text('Ligado'), findsOneWidget);
    await tester.tap(find.text('Entregue'));
    await tester.tap(find.text('Sair'));
    expect((opened, left), (1, 1));
  });
}
