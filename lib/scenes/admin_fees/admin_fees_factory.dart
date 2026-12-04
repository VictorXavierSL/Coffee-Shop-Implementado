import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_fees_coordinator.dart';
import 'admin_fees_server.dart';
import 'admin_fees_view.dart';
import 'admin_fees_view_model.dart';

abstract final class AdminFeesFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminFeesView(
        viewModel: AdminFeesViewModel(
          server: DefaultAdminFeesServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminFeesCoordinator(),
        ),
      ));
}
