import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'catalog_coordinator.dart';
import 'catalog_server.dart';
import 'catalog_view.dart';
import 'catalog_view_model.dart';

abstract final class CatalogFactory {
  /// [categoryId]: aberto pelo "Ver todos" ou pelo filtro da Home, já filtrado.
  /// [exitTab]: dentro da barra inferior (sem voltar; sair vai ao Início).
  static Widget make({String? categoryId, void Function()? exitTab, Key? key}) {
    final deps = AppDependencies.instance;
    final viewModel = CatalogViewModel(
      server: DefaultCatalogServer(catalogRepository: deps.catalogRepository),
      coordinator: DefaultCatalogCoordinator(exitTab: exitTab),
      isTab: exitTab != null,
      cartStore: deps.cartStore,
      initialCategoryId: categoryId,
    );
    return SoundZone(local: SoundLocal.catalogo, child: CatalogView(key: key, viewModel: viewModel));
  }
}
