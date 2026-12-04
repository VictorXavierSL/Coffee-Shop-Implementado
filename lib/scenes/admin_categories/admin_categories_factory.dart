import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_categories_coordinator.dart';
import 'admin_categories_server.dart';
import 'admin_categories_view.dart';
import 'admin_categories_view_model.dart';

abstract final class AdminCategoriesFactory {
  static Widget make() => AdminCategoriesView(
        viewModel: AdminCategoriesViewModel(
          server: DefaultAdminCategoriesServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminCategoriesCoordinator(),
        ),
      );
}
