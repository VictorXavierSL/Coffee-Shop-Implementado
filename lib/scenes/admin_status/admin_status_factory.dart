import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_status_coordinator.dart';
import 'admin_status_server.dart';
import 'admin_status_view.dart';
import 'admin_status_view_model.dart';

abstract final class AdminStatusFactory {
  static Widget make() => AdminStatusView(
        viewModel: AdminStatusViewModel(
          server: DefaultAdminStatusServer(monitoring: AppDependencies.instance.adminMonitoringRepository),
          coordinator: DefaultAdminStatusCoordinator(),
        ),
      );
}
