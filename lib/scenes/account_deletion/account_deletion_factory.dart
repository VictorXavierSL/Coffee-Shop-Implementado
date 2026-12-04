import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'account_deletion_coordinator.dart';
import 'account_deletion_server.dart';
import 'account_deletion_view.dart';
import 'account_deletion_view_model.dart';

abstract final class AccountDeletionFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.perfil,
      child: AccountDeletionView(
        viewModel: AccountDeletionViewModel(
          server: DefaultAccountDeletionServer(privacy: AppDependencies.instance.privacyRepository),
          coordinator: DefaultAccountDeletionCoordinator(),
        ),
      ));
}
