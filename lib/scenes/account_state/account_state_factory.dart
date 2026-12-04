import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import 'account_state_coordinator.dart';
import 'account_state_view.dart';
import 'account_state_view_model.dart';

abstract final class AccountStateFactory {
  static Widget make(ApiException error, {Future<User> Function()? retry}) => SoundZone(
      local: SoundLocal.conta,
      child: AccountStateView(
        viewModel: AccountStateViewModel(error: error, coordinator: DefaultAccountStateCoordinator(), retry: retry),
      ));
}
