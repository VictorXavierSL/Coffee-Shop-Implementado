import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'search_coordinator.dart';
import 'search_server.dart';
import 'search_view.dart';
import 'search_view_model.dart';

abstract final class SearchFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    final viewModel = SearchViewModel(
      server: DefaultSearchServer(catalogRepository: deps.catalogRepository, history: deps.searchHistory),
      coordinator: DefaultSearchCoordinator(),
      cartStore: deps.cartStore,
    );
    return SoundZone(local: SoundLocal.catalogo, child: SearchView(viewModel: viewModel));
  }
}
