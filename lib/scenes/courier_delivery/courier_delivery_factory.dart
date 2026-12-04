import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../courier_home/courier_home_server.dart';
import 'courier_delivery_coordinator.dart';
import 'courier_delivery_view.dart';
import 'courier_delivery_view_model.dart';

abstract final class CourierDeliveryFactory {
  static Widget make({required String orderId}) {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.entregador,
        child: CourierDeliveryView(
          viewModel: CourierDeliveryViewModel(
            orderId: orderId,
            server: DefaultCourierHomeServer(courier: deps.courierRepository, auth: deps.authRepository),
            coordinator: DefaultCourierDeliveryCoordinator(),
            location: deps.locationSource,
            navigation: deps.navigationLauncher,
            pending: deps.pendingMarks,
          ),
        ));
  }
}
