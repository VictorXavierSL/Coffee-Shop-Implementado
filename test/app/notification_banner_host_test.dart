import 'dart:async';

import 'package:coffee_shop/app/notifications/notification_banner_host.dart';
import 'package:coffee_shop/app/notifications/screen_tracker.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regressão (print do dono, 2026-12-03): o aviso curto fica no `builder` do MaterialApp, acima
/// do Navigator, sem `Overlay`; um tooltip dentro dele derrubava a tela (a do mapa, no print).
void main() {
  testWidgets('aviso aparece por cima de uma tela comum, sem erro, e some em 4 s', (tester) async {
    final news = StreamController<List<AppNotification>>();
    AppNotification? opened;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      navigatorObservers: [ScreenTracker.instance],
      builder: (context, child) => NotificationBannerHost(notifications: news.stream, onOpen: (n) => opened = n, child: child!),
      home: const Scaffold(body: Text('Mapa da entrega')),
    ));
    final n = AppNotification(
      id: 'ntf_1',
      type: 'at_door',
      title: 'Seu café está na porta!',
      body: 'Pedido 1001: o entregador chegou.',
      screen: NotificationScreen.orderDetail,
      orderId: 'ord_1001',
      read: false,
      createdAt: DateTime.utc(2026, 12, 3),
    );
    news.add([n, n]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Seu café está na porta!'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
    // Passar o mouse no "fechar" (onde o tooltip quebrava) e tocar no aviso.
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: tester.getCenter(find.byKey(const ValueKey('notification_banner_close'))));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('notification_banner')));
    await tester.pump();
    expect(opened?.id, 'ntf_1');
    news.add([n]);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Seu café está na porta!'), findsNothing);
    await gesture.removePointer();
    await news.close();
  });
}
