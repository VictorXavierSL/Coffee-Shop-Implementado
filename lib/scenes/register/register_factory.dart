import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'register_coordinator.dart';
import 'register_server.dart';
import 'register_view.dart';
import 'register_view_model.dart';

abstract final class RegisterFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.conta,
        child: RegisterView(
          viewModel: RegisterViewModel(
            server: DefaultRegisterServer(authRepository: deps.authRepository, legalRepository: deps.legalRepository),
            coordinator: DefaultRegisterCoordinator(),
          ),
        ));
  }
}
