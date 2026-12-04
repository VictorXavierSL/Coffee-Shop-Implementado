import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_user_detail_coordinator.dart';
import 'admin_user_detail_server.dart';
import 'admin_user_detail_view.dart';
import 'admin_user_detail_view_model.dart';

abstract final class AdminUserDetailFactory {
  /// [courier]: ficha do entregador, com os contadores da 028.
  static Widget make({required String userId, bool courier = false}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminUserDetailView(
        viewModel: AdminUserDetailViewModel(
          userId: userId,
          courier: courier,
          server: DefaultAdminUserDetailServer(people: AppDependencies.instance.adminPeopleRepository),
          coordinator: DefaultAdminUserDetailCoordinator(),
        ),
      ));
}
