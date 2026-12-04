import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'my_coupons_coordinator.dart';
import 'my_coupons_server.dart';

/// "Meus cupons" (022-B, US3): Disponíveis e Usados e expirados (90 dias). "Usar" aplica no
/// carrinho e abre o pedido; se o servidor recusar, mostra o motivo dele.
class MyCouponsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  MyCouponsViewModel({required MyCouponsServer server, required MyCouponsCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final MyCouponsServer _server;
  final MyCouponsCoordinator _coordinator;

  static const emptyAvailable = 'Nenhum cupom disponível agora.';
  static const emptyHistory = 'Nada nos últimos 90 dias.';

  List<AccountCoupon> _available = const [];
  List<CouponHistoryItem> _history = const [];
  String? _using;

  List<AccountCoupon> get available => _available;
  List<CouponHistoryItem> get history => _history;

  Future<void> load() => runBlocking(InterScreenTexts.myCoupons, _server.mine, (r) {
        _available = r.available;
        _history = r.history;
        notifyListeners();
      });

  Future<void> use(AccountCoupon coupon) async {
    if (_using != null) return;
    _using = coupon.code;
    notifyListeners();
    try {
      await _server.useInCart(coupon.code);
      _coordinator.goToOrder();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _coordinator.sessionExpired();
      } else {
        _coordinator.showMessage(AppMessageFactory.error(e.code.startsWith('coupon_') || e.code == 'cart_empty'
            ? e.message
            : ErrorCatalog.resolve(e).title));
      }
    } finally {
      _using = null;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.close();
      case _:
        break;
    }
  }

  static String _date(DateTime d) {
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
  }

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Meus cupons', onBack: _coordinator.close);

  List<CouponTileViewModel> get availableTiles => [
        for (final c in _available)
          CouponTileFactory.available(
            code: c.code,
            rule: c.rule,
            dateLabel: 'Válido até ${_date(c.expiresAt)}',
            expiresToday: c.expiresToday,
            isLoading: _using == c.code,
            onUse: () => use(c),
          ),
      ];

  List<CouponTileViewModel> get historyTiles => [
        for (final h in _history)
          CouponTileFactory.past(
            code: h.code,
            rule: h.rule,
            dateLabel: h.used
                ? 'Usado em ${_date(h.date)}${h.orderId == null ? '' : ' · Pedido ${h.orderId!.replaceFirst('ord_', '')}'}'
                : 'Venceu em ${_date(h.date)}',
          ),
      ];
}
