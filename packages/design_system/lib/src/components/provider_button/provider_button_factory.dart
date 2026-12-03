import 'package:flutter/widgets.dart';

import 'provider_button_view_model.dart';

abstract final class ProviderButtonFactory {
  static ProviderButtonViewModel google({VoidCallback? onPressed, bool isLoading = false}) => ProviderButtonViewModel(
      kind: ProviderKind.google, label: 'Continuar com Google', onPressed: onPressed, isLoading: isLoading);

  static ProviderButtonViewModel apple({VoidCallback? onPressed, bool isLoading = false}) => ProviderButtonViewModel(
      kind: ProviderKind.apple, label: 'Continuar com Apple', onPressed: onPressed, isLoading: isLoading);
}
