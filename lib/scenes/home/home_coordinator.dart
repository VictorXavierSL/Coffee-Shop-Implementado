import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';
import '../../app/transitions/search_bar_rise_route.dart';
import '../login/login_factory.dart';
import '../order/order_factory.dart';
import '../product_detail/product_detail_factory.dart';
import '../search/search_factory.dart';

abstract interface class HomeCoordinator {
  void goToProductDetail(String productId);
  void goToOrder();
  void goToLogin();

  /// Busca (031): a barra sobe ao topo ([barRect] = posição da barra na Home). Devolve `true`
  /// quando a pessoa tocou em "Ver catálogo" (a Home abre a aba Catálogo).
  Future<bool> goToSearch({Rect? barRect});

  /// Popup "INDICAÇÃO DO DIA" (006 US4).
  void showRecommendation(RecommendationDialogViewModel Function(VoidCallback close) build);

  /// `401 unauthorized` (spec 004 B5): apaga só a sessão e vai ao login.
  void sessionExpired();
  void showMessage(AppMessageViewModel message);
}

class DefaultHomeCoordinator implements HomeCoordinator {
  @override
  void goToProductDetail(String productId) =>
      AppNavigator.push<void>(ProductDetailFactory.make(productId));

  @override
  void goToOrder() => AppNavigator.push<void>(OrderFactory.make());

  @override
  void goToLogin() => AppNavigator.resetTo(LoginFactory.make());

  @override
  Future<bool> goToSearch({Rect? barRect}) async =>
      await AppNavigator.pushRoute<bool>(SearchBarRiseRoute<bool>(barRect: barRect, page: SearchFactory.make())) ??
      false;

  @override
  void showRecommendation(RecommendationDialogViewModel Function(VoidCallback close) build) {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) =>
          RecommendationDialogComponent(viewModel: build(() => Navigator.of(dialogContext).pop())),
    );
  }

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);
}
