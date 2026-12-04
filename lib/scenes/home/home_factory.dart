import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../../app/notifications/notification_destinations.dart';
import '../../app/app_navigator.dart';
import '../catalog/catalog_factory.dart';
import '../favorites/favorites_factory.dart';
import 'home_coordinator.dart';
import 'home_server.dart';
import 'home_view.dart';
import 'home_view_model.dart';

abstract final class HomeFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    NotificationDestinations.asCourier = false; // 029
    final server = DefaultHomeServer(
      catalogRepository: deps.catalogRepository,
      authRepository: deps.authRepository,
      searchHistory: deps.searchHistory,
    );
    final coordinator = DefaultHomeCoordinator();
    final viewModel = HomeViewModel(
      server: server,
      coordinator: coordinator,
      cartStore: deps.cartStore,
      favoritesStore: deps.favoritesStore,
      themeController: deps.themeController,
      lottery: deps.recommendationLottery,
      menuRequests: AppNavigator.menuRequests,
      notificationPoller: deps.notificationPoller,
      imageFor: (url) {
        final absolute = deps.absoluteUrl(url);
        return absolute == null ? null : NetworkImage(absolute);
      },
    );
    void backHome() => viewModel.selectTab(CoffeeTab.home);
    return SoundZone(
        local: SoundLocal.catalogo,
        child: HomeView(
          viewModel: viewModel,
          catalogTab: (categoryId, key) => CatalogFactory.make(categoryId: categoryId, exitTab: backHome, key: key),
          favoritesTab: (key) => FavoritesFactory.make(exitTab: backHome, key: key),
        ));
  }
}
