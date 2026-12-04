import 'package:design_system/design_system.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'terms_acceptance_coordinator.dart';
import 'terms_acceptance_server.dart';
import 'terms_acceptance_view.dart';
import 'terms_acceptance_view_model.dart';

abstract final class TermsAcceptanceFactory {
  static Widget make({required void Function(User user) onAccepted}) {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.conta,
        child: TermsAcceptanceView(
          viewModel: TermsAcceptanceViewModel(
            server: DefaultTermsAcceptanceServer(
                legalRepository: deps.legalRepository, authRepository: deps.authRepository),
            coordinator: DefaultTermsAcceptanceCoordinator(onAccepted: onAccepted),
          ),
        ));
  }
}
