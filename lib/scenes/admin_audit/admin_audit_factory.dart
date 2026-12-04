import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_audit_coordinator.dart';
import 'admin_audit_server.dart';
import 'admin_audit_view.dart';
import 'admin_audit_view_model.dart';

abstract final class AdminAuditFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.adm,
        child: AdminAuditView(
          viewModel: AdminAuditViewModel(
            server: DefaultAdminAuditServer(admin: deps.adminRepository, session: deps.sessionStore),
            coordinator: DefaultAdminAuditCoordinator(),
          ),
        ));
  }
}
