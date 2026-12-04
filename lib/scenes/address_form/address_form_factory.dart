import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'address_form_coordinator.dart';
import 'address_form_server.dart';
import 'address_form_view.dart';
import 'address_form_view_model.dart';

abstract final class AddressFormFactory {
  /// [firstAccess]: conta sem endereço depois do login (fila do `PostLoginRouter`).
  static Widget make({bool firstAccess = false, void Function(User user)? onSaved}) {
    final deps = AppDependencies.instance;
    return AddressFormView(
      viewModel: AddressFormViewModel(
        server:
            DefaultAddressFormServer(addressRepository: deps.addressRepository, authRepository: deps.authRepository),
        coordinator: DefaultAddressFormCoordinator(onSaved: onSaved),
        firstAccess: firstAccess,
      ),
    );
  }
}
