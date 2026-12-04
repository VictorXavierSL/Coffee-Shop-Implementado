import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_promotions_coordinator.dart';
import 'admin_promotions_server.dart';
import 'admin_promotions_view.dart';
import 'admin_promotions_view_model.dart';

abstract final class AdminPromotionsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminPromotionsView(
        viewModel: AdminPromotionsViewModel(
          server: DefaultAdminPromotionsServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminPromotionsCoordinator(),
        ),
      ));
}
