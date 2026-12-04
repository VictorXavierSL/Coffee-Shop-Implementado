import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_reviews_coordinator.dart';
import 'admin_reviews_server.dart';
import 'admin_reviews_view.dart';
import 'admin_reviews_view_model.dart';

abstract final class AdminReviewsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.adm,
      child: AdminReviewsView(
        viewModel: AdminReviewsViewModel(
          server: DefaultAdminReviewsServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminReviewsCoordinator(),
        ),
      ));
}
