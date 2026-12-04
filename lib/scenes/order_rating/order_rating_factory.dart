import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../../app/notifications/screen_tracker.dart';
import 'order_rating_coordinator.dart';
import 'order_rating_server.dart';
import 'order_rating_view.dart';
import 'order_rating_view_model.dart';

abstract final class OrderRatingFactory {
  static Widget make(String orderId) {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.entrega,
        child: ScreenSubjectScope(
          subject: ScreenSubject(ScreenKind.orderRating, orderId), // 020
          child: OrderRatingView(
            viewModel: OrderRatingViewModel(
              orderId: orderId,
              server: DefaultOrderRatingServer(
                orderRepository: deps.orderRepository,
                catalogRepository: deps.catalogRepository,
                reviewRepository: deps.reviewRepository,
              ),
              coordinator: DefaultOrderRatingCoordinator(),
            ),
          ),
        ));
  }
}
