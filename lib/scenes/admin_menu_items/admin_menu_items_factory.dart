import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_menu_items_coordinator.dart';
import 'admin_menu_items_server.dart';
import 'admin_menu_items_view.dart';
import 'admin_menu_items_view_model.dart';

abstract final class AdminMenuItemsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminMenuItemsView(
        viewModel: AdminMenuItemsViewModel(
          server: DefaultAdminMenuItemsServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminMenuItemsCoordinator(),
        ),
      ));
}
