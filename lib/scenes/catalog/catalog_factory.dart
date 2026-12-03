import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'catalog_coordinator.dart';
import 'catalog_server.dart';
import 'catalog_view.dart';
import 'catalog_view_model.dart';

abstract final class CatalogFactory {
  /// [categoryId]: aberto pelo "Ver todos" ou pelo filtro da Home, já filtrado.
  static Widget make({String? categoryId}) {
    final deps = AppDependencies.instance;
    final viewModel = CatalogViewModel(
      server: DefaultCatalogServer(catalogRepository: deps.catalogRepository),
      coordinator: DefaultCatalogCoordinator(),
      cartStore: deps.cartStore,
      initialCategoryId: categoryId,
    );
    return CatalogView(viewModel: viewModel);
  }
}
