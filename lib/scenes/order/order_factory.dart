import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'order_coordinator.dart';
import 'order_server.dart';
import 'order_view.dart';
import 'order_view_model.dart';

abstract final class OrderFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    final server = DefaultOrderServer(
      orderRepository: deps.orderRepository,
      authRepository: deps.authRepository,
      cardRepository: deps.cardRepository,
      couponRepository: deps.couponRepository,
    );
    final coordinator = DefaultOrderCoordinator();
    final viewModel = OrderViewModel(
      server: server,
      coordinator: coordinator,
      cartStore: deps.cartStore,
    );
    return SoundZone(local: SoundLocal.carrinho, child: OrderView(viewModel: viewModel));
  }
}
