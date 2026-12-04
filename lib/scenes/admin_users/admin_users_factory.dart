import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_users_coordinator.dart';
import 'admin_users_server.dart';
import 'admin_users_view.dart';
import 'admin_users_view_model.dart';

abstract final class AdminUsersFactory {
  /// [couriers]: a lista de Entregadores (026 US6), separada da de usuários.
  static Widget make({bool couriers = false}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminUsersView(
        viewModel: AdminUsersViewModel(
          couriers: couriers,
          server: DefaultAdminUsersServer(people: AppDependencies.instance.adminPeopleRepository),
          coordinator: DefaultAdminUsersCoordinator(),
        ),
      ));
}
