import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'product_detail_coordinator.dart';
import 'product_detail_server.dart';
import 'product_detail_view.dart';
import 'product_detail_view_model.dart';

abstract final class ProductDetailFactory {
  /// "Editar" do carrinho (023): os detalhes abrem com as escolhas da linha e "Salvar alterações".
  static Widget edit(CartLine line) => make(line.productId, editing: line);

  static Widget make(String productId, {CartLine? editing}) {
    final deps = AppDependencies.instance;
    final server = DefaultProductDetailServer(catalogRepository: deps.catalogRepository);
    final coordinator = DefaultProductDetailCoordinator();
    final viewModel = ProductDetailViewModel(
      productId: productId,
      server: server,
      coordinator: coordinator,
      cartStore: deps.cartStore,
      favoritesStore: deps.favoritesStore,
      editing: editing,
      reviewServer: DefaultProductReviewServer(reviewRepository: deps.reviewRepository),
    );
    return SoundZone(local: SoundLocal.catalogo, child: ProductDetailView(viewModel: viewModel));
  }
}
