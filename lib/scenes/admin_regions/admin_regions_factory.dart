import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_regions_coordinator.dart';
import 'admin_regions_server.dart';
import 'admin_regions_view.dart';
import 'admin_regions_view_model.dart';

abstract final class AdminRegionsFactory {
  static Widget make({required DashboardPeriod period}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminRegionsView(
        viewModel: AdminRegionsViewModel(
          server: DefaultAdminRegionsServer(monitoring: AppDependencies.instance.adminMonitoringRepository),
          coordinator: DefaultAdminRegionsCoordinator(),
          period: period,
        ),
      ));
}
