import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_order_detail_coordinator.dart';
import 'admin_order_detail_server.dart';
import 'admin_order_detail_view.dart';
import 'admin_order_detail_view_model.dart';

abstract final class AdminOrderDetailFactory {
  static Widget make(String orderId) => AdminOrderDetailView(
        viewModel: AdminOrderDetailViewModel(
          orderId: orderId,
          server: DefaultAdminOrderDetailServer(
              admin: AppDependencies.instance.adminRepository, people: AppDependencies.instance.adminPeopleRepository),
          coordinator: DefaultAdminOrderDetailCoordinator(),
        ),
      );
}
