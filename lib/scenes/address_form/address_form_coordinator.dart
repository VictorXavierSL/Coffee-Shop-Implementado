import 'package:core/core.dart';

import '../../app/app_navigator.dart';

abstract interface class AddressFormCoordinator {
  void saved(User user);
  void close();
}

class DefaultAddressFormCoordinator implements AddressFormCoordinator {
  DefaultAddressFormCoordinator({required this.onSaved});

  /// Primeiro acesso: segue a fila do `PostLoginRouter`. Edição: volta à tela anterior.
  final void Function(User user)? onSaved;

  @override
  void saved(User user) {
    final next = onSaved;
    next == null ? AppNavigator.pop<bool>(true) : next(user);
  }

  @override
  void close() => AppNavigator.pop<bool>(false);
}
