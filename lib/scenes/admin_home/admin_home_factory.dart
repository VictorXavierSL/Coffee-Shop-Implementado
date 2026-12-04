import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_home_coordinator.dart';
import 'admin_home_server.dart';
import 'admin_home_view.dart';
import 'admin_home_view_model.dart';

abstract final class AdminHomeFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return AdminHomeView(
      viewModel: AdminHomeViewModel(
        server: DefaultAdminHomeServer(admin: deps.adminRepository, auth: deps.authRepository),
        coordinator: DefaultAdminHomeCoordinator(),
      ),
    );
  }
}
