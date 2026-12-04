import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_orders_coordinator.dart';
import 'admin_orders_server.dart';
import 'admin_orders_view.dart';
import 'admin_orders_view_model.dart';

abstract final class AdminOrdersFactory {
  static Widget make({AdminOrderFilter filter = AdminOrderFilter.today}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminOrdersView(
        viewModel: AdminOrdersViewModel(
          server: DefaultAdminOrdersServer(admin: AppDependencies.instance.adminRepository),
          coordinator: DefaultAdminOrdersCoordinator(),
          filter: filter,
        ),
      ));
}
