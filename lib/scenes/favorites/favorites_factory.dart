import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'favorites_coordinator.dart';
import 'favorites_server.dart';
import 'favorites_view.dart';
import 'favorites_view_model.dart';

abstract final class FavoritesFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    final viewModel = FavoritesViewModel(
      server: DefaultFavoritesServer(repository: deps.favoritesRepository),
      coordinator: DefaultFavoritesCoordinator(),
      favoritesStore: deps.favoritesStore,
    );
    return FavoritesView(viewModel: viewModel);
  }
}
