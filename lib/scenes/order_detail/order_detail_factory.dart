import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../../app/notifications/screen_tracker.dart';
import 'order_detail_coordinator.dart';
import 'order_detail_server.dart';
import 'order_detail_view.dart';
import 'order_detail_view_model.dart';

abstract final class OrderDetailFactory {
  static Widget make(String orderId) {
    final deps = AppDependencies.instance;
    final viewModel = OrderDetailViewModel(
      orderId: orderId,
      server:
          DefaultOrderDetailServer(orderRepository: deps.orderRepository, documentRepository: deps.documentRepository),
      fileSaver: deps.fileSaver,
      coordinator: DefaultOrderDetailCoordinator(),
    );
    // 020: o aviso curto de um assunto deste pedido não aparece aqui (a tela já mostra).
    return SoundZone(
        local: SoundLocal.entrega,
        child: ScreenSubjectScope(
          subject: ScreenSubject(ScreenKind.orderDetail, orderId),
          child: OrderDetailView(viewModel: viewModel),
        ));
  }
}
