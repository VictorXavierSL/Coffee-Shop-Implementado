import 'package:core/core.dart';
import 'package:flutter/widgets.dart';

import 'payment_result_coordinator.dart';
import 'payment_result_server.dart';
import 'payment_result_view.dart';
import 'payment_result_view_model.dart';

abstract final class PaymentResultSceneFactory {
  static Widget make(Order order) => PaymentResultView(
        viewModel: PaymentResultViewModel(
          server: DefaultPaymentResultServer(order),
          coordinator: DefaultPaymentResultCoordinator(),
        ),
      );
}
