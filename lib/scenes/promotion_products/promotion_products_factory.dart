import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'promotion_products_coordinator.dart';
import 'promotion_products_server.dart';
import 'promotion_products_view.dart';
import 'promotion_products_view_model.dart';

abstract final class PromotionProductsFactory {
  static Widget make(Promotion promotion) {
    final deps = AppDependencies.instance;
    return PromotionProductsView(
      viewModel: PromotionProductsViewModel(
        server: DefaultPromotionProductsServer(catalog: deps.catalogRepository),
        coordinator: DefaultPromotionProductsCoordinator(),
        promotion: promotion,
        cartStore: deps.cartStore,
      ),
    );
  }
}
