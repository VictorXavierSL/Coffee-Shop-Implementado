import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_coupons_coordinator.dart';
import 'admin_coupons_server.dart';

/// Cupons (025 US2): código, desconto, usos e total concedido; cupom já usado aparece travado.
class AdminCouponsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminCouponsViewModel({required AdminCouponsServer server, required AdminCouponsCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminCouponsServer _server;
  final AdminCouponsCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  List<AdminCoupon> _coupons = const [];
  List<AdminCoupon> get coupons => _coupons;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminCoupons, _server.coupons, (List<AdminCoupon> list) {
      _coupons = list;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  Future<void> open(String? couponId) async {
    await _coordinator.openCoupon(couponId);
    await load();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  /// "15%" ou "R$ 5,00".
  static String discount(AdminCoupon c) => c.kind == 'percent' ? '${AdminInput.text(c.value, decimals: 0)}%' : Formatters.money(c.value);

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Cupons', onBack: _coordinator.close);

  ActionButtonViewModel get newButton => ActionButtonFactory.primary(label: 'Novo cupom', onPressed: () => open(null));

  List<ShortcutRowViewModel> get rows => [
        for (final c in _coupons)
          ShortcutRowFactory.make(
            icon: c.locked ? Icons.lock_outline_rounded : Icons.confirmation_number_outlined,
            label: '${c.code} · ${discount(c)}',
            trailing: c.uses == 0 ? 'Sem uso' : '${c.uses} ${c.uses == 1 ? 'uso' : 'usos'} · ${Formatters.money(c.discountTotal)}',
            onTap: () => open(c.id),
          ),
      ];
}
