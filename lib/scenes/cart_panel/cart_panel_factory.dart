import 'package:design_system/design_system.dart' show SoundLocal, SoundZone;
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../../app/app_navigator.dart';
import 'cart_panel_coordinator.dart';
import 'cart_panel_server.dart';
import 'cart_panel_view.dart';
import 'cart_panel_view_model.dart';

abstract final class CartPanelSceneFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.carrinho,
        child: CartPanelView(
          viewModel: CartPanelViewModel(
            server: DefaultCartPanelServer(authRepository: deps.authRepository),
            coordinator: DefaultCartPanelCoordinator(),
            cartStore: deps.cartStore,
          ),
        ));
  }

  /// Abre o painel lateral (ícone de sacola no topo, 007 D-C).
  static Future<void> show() => AppNavigator.showCartPanel<void>(make());
}
