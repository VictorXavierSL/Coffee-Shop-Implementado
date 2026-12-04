import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'promotions_coordinator.dart';
import 'promotions_server.dart';
import 'promotions_view.dart';
import 'promotions_view_model.dart';

abstract final class PromotionsFactory {
  /// [highlightId]: a promoção do banner da Home, em destaque no topo.
  static Widget make({String? highlightId}) {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.catalogo,
        child: PromotionsView(
          viewModel: PromotionsViewModel(
            server: DefaultPromotionsServer(catalog: deps.catalogRepository, coupons: deps.couponRepository),
            coordinator: DefaultPromotionsCoordinator(),
            highlightId: highlightId,
            cartStore: deps.cartStore,
          ),
        ));
  }
}
