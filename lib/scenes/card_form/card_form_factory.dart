import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'card_form_coordinator.dart';
import 'card_form_server.dart';
import 'card_form_view.dart';
import 'card_form_view_model.dart';

abstract final class CardFormFactory {
  /// Cadastro de cartão de demonstração (011-A). Fecha com o `SavedCard` novo ou `null`.
  static Widget make() => CardFormView(
        viewModel: CardFormViewModel(
          server: DefaultCardFormServer(cardRepository: AppDependencies.instance.cardRepository),
          coordinator: DefaultCardFormCoordinator(),
        ),
      );
}
