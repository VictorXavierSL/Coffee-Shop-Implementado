import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_dashboard_coordinator.dart';
import 'admin_dashboard_server.dart';
import 'admin_dashboard_view.dart';
import 'admin_dashboard_view_model.dart';

abstract final class AdminDashboardFactory {
  /// "Vendas do dia" (024) abre no "Hoje".
  static Widget make({DashboardPeriod period = const DashboardPeriod.today()}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminDashboardView(
        viewModel: AdminDashboardViewModel(
          server: DefaultAdminDashboardServer(monitoring: AppDependencies.instance.adminMonitoringRepository),
          coordinator: DefaultAdminDashboardCoordinator(),
          period: period,
        ),
      ));
}
