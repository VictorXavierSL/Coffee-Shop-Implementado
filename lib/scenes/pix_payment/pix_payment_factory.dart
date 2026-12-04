import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../../app/notifications/screen_tracker.dart';
import 'pix_payment_coordinator.dart';
import 'pix_payment_server.dart';
import 'pix_payment_view.dart';
import 'pix_payment_view_model.dart';

abstract final class PixPaymentFactory {
  /// Tela do Pix do pedido [orderId]; devolve (pelo `pop`) o destino escolhido no resultado.
  static Widget make(String orderId) => SoundZone(
      local: SoundLocal.carrinho,
      child: ScreenSubjectScope(
        subject: ScreenSubject(ScreenKind.pix, orderId), // 020
        child: PixPaymentView(
          viewModel: PixPaymentViewModel(
            orderId: orderId,
            server: DefaultPixPaymentServer(orderRepository: AppDependencies.instance.orderRepository),
            coordinator: DefaultPixPaymentCoordinator(),
          ),
        ),
      ));
}
