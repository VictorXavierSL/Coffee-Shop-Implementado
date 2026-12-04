import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'favorites_coordinator.dart';
import 'favorites_server.dart';
import 'favorites_view.dart';
import 'favorites_view_model.dart';

abstract final class FavoritesFactory {
  /// [exitTab]: dentro da barra inferior (sem voltar; "Ver cardápio" vai ao Início).
  static Widget make({void Function()? exitTab, Key? key}) {
    final deps = AppDependencies.instance;
    final viewModel = FavoritesViewModel(
      server: DefaultFavoritesServer(repository: deps.favoritesRepository),
      coordinator: DefaultFavoritesCoordinator(exitTab: exitTab),
      isTab: exitTab != null,
      favoritesStore: deps.favoritesStore,
      cartStore: deps.cartStore,
    );
    return SoundZone(local: SoundLocal.catalogo, child: FavoritesView(key: key, viewModel: viewModel));
  }
}
