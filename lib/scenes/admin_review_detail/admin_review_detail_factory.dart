import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_review_detail_coordinator.dart';
import 'admin_review_detail_server.dart';
import 'admin_review_detail_view.dart';
import 'admin_review_detail_view_model.dart';

abstract final class AdminReviewDetailFactory {
  static Widget make({required String orderId}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminReviewDetailView(
        viewModel: AdminReviewDetailViewModel(
          orderId: orderId,
          server: DefaultAdminReviewDetailServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminReviewDetailCoordinator(),
        ),
      ));
}
