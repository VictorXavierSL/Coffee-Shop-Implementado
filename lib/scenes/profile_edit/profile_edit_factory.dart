import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'profile_edit_coordinator.dart';
import 'profile_edit_server.dart';
import 'profile_edit_view.dart';
import 'profile_edit_view_model.dart';

abstract final class ProfileEditFactory {
  static Widget make(User user) {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.perfil,
        child: ProfileEditView(
          viewModel: ProfileEditViewModel(
            user: user,
            server: DefaultProfileEditServer(profile: deps.profileRepository, auth: deps.authRepository),
            coordinator: DefaultProfileEditCoordinator(),
          ),
          imageFor: (url) {
            final absolute = deps.absoluteUrl(url);
            return absolute == null ? null : NetworkImage(absolute);
          },
        ));
  }
}
