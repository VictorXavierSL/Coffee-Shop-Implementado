import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'my_cards_coordinator.dart';
import 'my_cards_server.dart';
import 'my_cards_view.dart';
import 'my_cards_view_model.dart';

abstract final class MyCardsFactory {
  static Widget make() => SoundZone(
      local: SoundLocal.perfil,
      child: MyCardsView(
        viewModel: MyCardsViewModel(
          server: DefaultMyCardsServer(repository: AppDependencies.instance.cardRepository),
          coordinator: DefaultMyCardsCoordinator(),
        ),
      ));
}
