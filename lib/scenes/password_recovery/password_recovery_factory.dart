import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'password_recovery_coordinator.dart';
import 'password_recovery_server.dart';
import 'password_recovery_view.dart';
import 'password_recovery_view_model.dart';

abstract final class PasswordRecoveryFactory {
  static Widget make({String identifier = ''}) => SoundZone(
      local: SoundLocal.conta,
      child: PasswordRecoveryView(
        viewModel: PasswordRecoveryViewModel(
          server: DefaultPasswordRecoveryServer(authRepository: AppDependencies.instance.authRepository),
          coordinator: DefaultPasswordRecoveryCoordinator(),
          identifier: identifier,
        ),
      ));
}
