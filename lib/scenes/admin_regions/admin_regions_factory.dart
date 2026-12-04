import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_regions_coordinator.dart';
import 'admin_regions_server.dart';
import 'admin_regions_view.dart';
import 'admin_regions_view_model.dart';

abstract final class AdminRegionsFactory {
  static Widget make({required DashboardPeriod period}) => AdminRegionsView(
        viewModel: AdminRegionsViewModel(
          server: DefaultAdminRegionsServer(monitoring: AppDependencies.instance.adminMonitoringRepository),
          coordinator: DefaultAdminRegionsCoordinator(),
          period: period,
        ),
      );
}
