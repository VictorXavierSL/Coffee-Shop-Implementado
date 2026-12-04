import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_demo_coordinator.dart';
import 'admin_demo_server.dart';
import 'admin_demo_view.dart';
import 'admin_demo_view_model.dart';

abstract final class AdminDemoFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.adm,
        child: AdminDemoView(
          viewModel: AdminDemoViewModel(
            server: DefaultAdminDemoServer(admin: deps.adminRepository, auth: deps.authRepository),
            coordinator: DefaultAdminDemoCoordinator(),
          ),
        ));
  }
}
