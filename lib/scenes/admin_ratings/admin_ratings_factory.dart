import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_ratings_coordinator.dart';
import 'admin_ratings_server.dart';
import 'admin_ratings_view.dart';
import 'admin_ratings_view_model.dart';

abstract final class AdminRatingsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminRatingsView(
        viewModel: AdminRatingsViewModel(
          server: DefaultAdminRatingsServer(people: AppDependencies.instance.adminPeopleRepository),
          coordinator: DefaultAdminRatingsCoordinator(),
        ),
      ));
}
