import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// 020 T010/T015: lista, aviso curto e contador "9+".
void main() {
  test('contador da aba Notificações para em "9+"; a Sacola mostra o número', () {
    final bar = BottomNavBarFactory.coffeeShop(selected: CoffeeTab.home, bagCount: 12, notificationCount: 12);
    expect((bar.items[3].badgeLabel, bar.items[4].badgeLabel), ('12', '9+'));
    expect(BottomNavBarFactory.coffeeShop(selected: CoffeeTab.home, notificationCount: 9).items[4].badgeLabel, '9');
  });

  testWidgets('tile não lida tem o ponto; toque volta para a cena; texto literal', (tester) async {
    var taps = 0;
    var banner = 0;
    await tester.pumpWidget(themed(Column(children: [
      NotificationTileComponent(
        viewModel: NotificationTileFactory.make(
            type: 'order_confirmed', title: '<b>Pedido confirmado</b>', body: 'Pedido 1001', timeLabel: 'há 5 min', unread: true, onTap: () => taps++),
      ),
      NotificationTileComponent(
        viewModel: NotificationTileFactory.make(type: 'futuro', title: 'Lida', body: 'x', timeLabel: 'ontem'),
      ),
      NotificationBannerComponent(
        viewModel: NotificationBannerFactory.make(type: 'pix_expiring', title: 'Seu Pix expira em 2 minutos', body: 'Pedido 1001', extraCount: 2, onTap: () => banner++),
      ),
    ])));
    expect(find.text('<b>Pedido confirmado</b>'), findsOneWidget);
    expect(find.byKey(const ValueKey('notification_unread_dot')), findsOneWidget);
    expect(find.text('+2'), findsOneWidget);
    await tester.tap(find.text('<b>Pedido confirmado</b>'));
    await tester.tap(find.byKey(const ValueKey('notification_banner')));
    expect((taps, banner), (1, 1));
  });
}
