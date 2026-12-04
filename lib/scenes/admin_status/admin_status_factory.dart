import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_status_coordinator.dart';
import 'admin_status_server.dart';
import 'admin_status_view.dart';
import 'admin_status_view_model.dart';

abstract final class AdminStatusFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminStatusView(
        viewModel: AdminStatusViewModel(
          server: DefaultAdminStatusServer(monitoring: AppDependencies.instance.adminMonitoringRepository),
          coordinator: DefaultAdminStatusCoordinator(),
        ),
      ));
}
