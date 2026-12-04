import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'password_coordinator.dart';
import 'password_server.dart';
import 'password_view.dart';
import 'password_view_model.dart';

abstract final class PasswordFactory {
  /// [overlay]: por cima da tela em uso (sessão expirada); fecha com `true` ao entrar.
  static Widget make(RememberedAccount account, {bool overlay = false, String? reason}) {
    final deps = AppDependencies.instance;
    final url = deps.absoluteUrl(account.avatarUrl);
    return SoundZone(
        local: SoundLocal.conta,
        child: PasswordView(
          viewModel: PasswordViewModel(
            account: account,
            server: DefaultPasswordServer(authRepository: deps.authRepository),
            coordinator: DefaultPasswordCoordinator(overlay: overlay),
            reason: reason,
            avatarImage: url == null ? null : NetworkImage(url),
          ),
        ));
  }
}
