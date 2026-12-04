import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_reviews_coordinator.dart';
import 'admin_reviews_server.dart';
import 'admin_reviews_view.dart';
import 'admin_reviews_view_model.dart';

abstract final class AdminReviewsFactory {
  static Widget make() => AdminReviewsView(
        viewModel: AdminReviewsViewModel(
          server: DefaultAdminReviewsServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminReviewsCoordinator(),
        ),
      );
}
