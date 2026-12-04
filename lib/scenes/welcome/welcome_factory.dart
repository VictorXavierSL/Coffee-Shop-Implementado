import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'welcome_coordinator.dart';
import 'welcome_server.dart';
import 'welcome_view.dart';
import 'welcome_view_model.dart';

abstract final class WelcomeFactory {
  static Widget make(RememberedAccount account) {
    final deps = AppDependencies.instance;
    final url = deps.absoluteUrl(account.avatarUrl);
    return SoundZone(
        local: SoundLocal.conta,
        child: WelcomeView(
          viewModel: WelcomeViewModel(
            account: account,
            server: DefaultWelcomeServer(authRepository: deps.authRepository),
            coordinator: DefaultWelcomeCoordinator(),
            avatarImage: url == null ? null : NetworkImage(url),
          ),
        ));
  }
}
