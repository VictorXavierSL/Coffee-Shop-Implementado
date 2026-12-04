import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'my_coupons_coordinator.dart';
import 'my_coupons_server.dart';
import 'my_coupons_view.dart';
import 'my_coupons_view_model.dart';

abstract final class MyCouponsFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.perfil,
        child: MyCouponsView(
          viewModel: MyCouponsViewModel(
            server: DefaultMyCouponsServer(coupons: deps.couponRepository, cart: deps.cartStore),
            coordinator: DefaultMyCouponsCoordinator(),
          ),
        ));
  }
}
