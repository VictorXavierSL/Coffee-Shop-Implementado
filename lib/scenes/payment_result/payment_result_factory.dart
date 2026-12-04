import 'package:design_system/design_system.dart' show SoundLocal, SoundZone;
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import '../../app/notifications/screen_tracker.dart';
import 'payment_result_coordinator.dart';
import 'payment_result_server.dart';
import 'payment_result_view.dart';
import 'payment_result_view_model.dart';

abstract final class PaymentResultSceneFactory {
  /// 020: resultado em tela inteira; o aviso curto espera a pessoa sair dele.
  static Widget make(Order order) => SoundZone(
      local: SoundLocal.carrinho,
      child: ScreenSubjectScope(
        subject: const ScreenSubject(ScreenKind.fullScreenAnimation),
        child: PaymentResultView(
          viewModel: PaymentResultViewModel(
            server: DefaultPaymentResultServer(order),
            coordinator: DefaultPaymentResultCoordinator(),
          ),
        ),
      ));
}
