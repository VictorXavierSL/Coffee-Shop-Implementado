import 'dart:async';

import 'package:coffee_shop/app/notifications/banner_rule.dart';
import 'package:coffee_shop/app/notifications/notification_poller.dart';
import 'package:coffee_shop/app/notifications/screen_tracker.dart';
import 'package:coffee_shop/app/inter_screens/forced_inter_screen_host.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositório falso: as notificações e o contador ficam na memória.
class _Repo implements NotificationRepository {
  final items = <AppNotification>[];
  Object? fail;
  int unreadCalls = 0;

  AppNotification add(String id, {String type = 'order_confirmed', String orderId = 'ord_1', bool read = false}) {
    final n = AppNotification(
      id: id,
      type: type,
      title: 't $id',
      body: 'b',
      screen: type == 'pix_expiring' ? NotificationScreen.pix : NotificationScreen.orderDetail,
      orderId: orderId,
      read: read,
      createdAt: DateTime.utc(2026, 12, 3),
    );
    items.insert(0, n);
    return n;
  }

  /// Inter tela que o ADM forçou (024): entregue na próxima volta e esquecida.
  String? forced;

  @override
  Future<UnreadSummary> unreadSummary() async {
    final count = await unreadCount();
    final screen = forced;
    forced = null;
    return UnreadSummary(count: count, demoInterScreen: screen);
  }

  @override
  Future<int> unreadCount() async {
    unreadCalls++;
    if (fail != null) throw fail!;
    return items.where((n) => !n.read).length;
  }

  @override
  Future<NotificationPage> page({String? cursor}) async => NotificationPage(items: List.of(items));

  @override
  Future<List<AppNotification>> since(String? lastId) async {
    final i = lastId == null ? -1 : items.indexWhere((n) => n.id == lastId);
    return i < 0 ? List.of(items) : items.sublist(0, i);
  }

  @override
  Future<void> markRead(String id) async {}

  @override
  Future<void> markAllRead() async {}
}

/// Timer manual: [fire] faz uma volta.
class _Clock {
  void Function(Timer)? tick;
  Timer periodic(Duration d, void Function(Timer) f) {
    tick = f;
    return _FakeTimer();
  }
}

class _FakeTimer implements Timer {
  bool active = true;
  @override
  void cancel() => active = false;
  @override
  bool get isActive => active;
  @override
  int get tick => 0;
}

AppNotification _n(String type, {String orderId = 'ord_1', NotificationScreen? screen}) => AppNotification(
      id: 'x',
      type: type,
      title: 't',
      body: 'b',
      screen: screen ?? NotificationScreen.orderDetail,
      orderId: orderId,
      read: false,
      createdAt: DateTime.utc(2026),
    );

Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('NotificationPoller (020 T011)', () {
    late _Repo repo;
    late _Clock clock;
    late NotificationPoller poller;

    setUp(() {
      repo = _Repo();
      clock = _Clock();
      poller = NotificationPoller(repository: repo, periodic: clock.periodic);
    });
    tearDown(() => poller.dispose());

    test('o que já existia não vira aviso; a nova vira; falha mantém o número', () async {
      repo.add('ntf_1');
      final fresh = <List<AppNotification>>[];
      poller.fresh.listen(fresh.add);
      poller.start();
      await settle(); // a primeira volta do start
      expect((poller.unread.value, fresh.length), (1, 0));

      repo.add('ntf_2', type: 'out_for_delivery');
      await poller.poll();
      await Future<void>.delayed(Duration.zero);
      expect(poller.unread.value, 2);
      expect(fresh.single.map((n) => n.id).join(), 'ntf_2');

      repo.fail = const ApiException(statusCode: 0, code: 'network_error', message: 'x');
      await poller.poll();
      expect(poller.unread.value, 2);
    });

    test('inter tela forçada pelo ADM (024) sai em interScreens e aparece por cima do app', () async {
      final codes = <String>[];
      poller.interScreens.listen(codes.add);
      final host = ForcedInterScreenController(poller.interScreens);
      repo.forced = 'server_down';
      await poller.poll();
      await Future<void>.delayed(Duration.zero);
      expect(codes, ['server_down']);
      expect(host.interScreen?.kind, InterScreenKind.serverDown);
      await poller.poll();
      await Future<void>.delayed(Duration.zero);
      expect(codes, ['server_down'], reason: 'cada envio aparece uma vez');
      host.dispose();
    });

    test('pausado não busca; 401 e "Sair" param e zeram', () async {
      repo.add('ntf_1');
      poller.start();
      await settle(); // a primeira volta do start
      poller.pause();
      final calls = repo.unreadCalls;
      await poller.poll();
      expect(repo.unreadCalls, calls);
      poller.resume();
      await poller.poll();
      repo.fail = const ApiException(statusCode: 401, code: 'unauthorized', message: 'x');
      await poller.poll();
      expect((poller.isRunning, poller.unread.value), (false, 0));
    });
  });

  group('bannerDecision (020 T016)', () {
    test('Home e a lista: não mostra; tela do mesmo assunto: não mostra; outra: mostra', () {
      expect(bannerDecision(const ScreenSubject(ScreenKind.home), _n('at_door')), BannerDecision.drop);
      expect(bannerDecision(const ScreenSubject(ScreenKind.notifications), _n('at_door')), BannerDecision.drop);
      expect(bannerDecision(const ScreenSubject(ScreenKind.orderDetail, 'ord_1'), _n('at_door')), BannerDecision.drop);
      expect(bannerDecision(const ScreenSubject(ScreenKind.orderDetail, 'ord_2'), _n('at_door')), BannerDecision.show);
      expect(bannerDecision(const ScreenSubject(ScreenKind.pix, 'ord_1'), _n('pix_expiring', screen: NotificationScreen.pix)),
          BannerDecision.drop);
      // No Pix do pedido, o "Pedido confirmado" do mesmo pedido ainda aparece (outra tela de destino).
      expect(bannerDecision(const ScreenSubject(ScreenKind.pix, 'ord_1'), _n('order_confirmed')), BannerDecision.show);
      expect(bannerDecision(ScreenSubject.other, _n('rate_order')), BannerDecision.show);
    });

    test('animação em tela inteira: espera', () {
      expect(bannerDecision(const ScreenSubject(ScreenKind.fullScreenAnimation), _n('order_confirmed')), BannerDecision.hold);
    });
  });
}
