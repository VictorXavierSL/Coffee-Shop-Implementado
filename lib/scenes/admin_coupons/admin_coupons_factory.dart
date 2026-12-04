import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_coupons_coordinator.dart';
import 'admin_coupons_server.dart';
import 'admin_coupons_view.dart';
import 'admin_coupons_view_model.dart';

abstract final class AdminCouponsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminCouponsView(
        viewModel: AdminCouponsViewModel(
          server: DefaultAdminCouponsServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminCouponsCoordinator(),
        ),
      ));
}
