import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import 'account_state_coordinator.dart';
import 'account_state_view.dart';
import 'account_state_view_model.dart';

abstract final class AccountStateFactory {
  static Widget make(ApiException error, {Future<User> Function()? retry}) => AccountStateView(
        viewModel: AccountStateViewModel(error: error, coordinator: DefaultAccountStateCoordinator(), retry: retry),
      );
}
