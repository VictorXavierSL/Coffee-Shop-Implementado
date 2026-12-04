import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_extras_coordinator.dart';
import 'admin_extras_server.dart';
import 'admin_extras_view.dart';
import 'admin_extras_view_model.dart';

abstract final class AdminExtrasFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminExtrasView(
        viewModel: AdminExtrasViewModel(
          server: DefaultAdminExtrasServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminExtrasCoordinator(),
        ),
      ));
}
