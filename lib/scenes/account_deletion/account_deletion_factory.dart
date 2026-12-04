import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'account_deletion_coordinator.dart';
import 'account_deletion_server.dart';
import 'account_deletion_view.dart';
import 'account_deletion_view_model.dart';

abstract final class AccountDeletionFactory {
  static Widget make() => AccountDeletionView(
        viewModel: AccountDeletionViewModel(
          server: DefaultAccountDeletionServer(privacy: AppDependencies.instance.privacyRepository),
          coordinator: DefaultAccountDeletionCoordinator(),
        ),
      );
}
