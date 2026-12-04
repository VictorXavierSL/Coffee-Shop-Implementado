import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import '../../app/notifications/notification_destinations.dart';
import 'courier_home_coordinator.dart';
import 'courier_home_server.dart';
import 'courier_home_view.dart';
import 'courier_home_view_model.dart';

abstract final class CourierHomeFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    NotificationDestinations.asCourier = true; // 029: o aviso do chat abre a conversa pelas rotas do entregador
    return SoundZone(
        local: SoundLocal.entregador,
        child: CourierHomeView(
          viewModel: CourierHomeViewModel(
            server: DefaultCourierHomeServer(courier: deps.courierRepository, auth: deps.authRepository),
            coordinator: DefaultCourierHomeCoordinator(),
            location: deps.locationSource,
            pending: deps.pendingMarks,
            notifications: deps.notificationPoller,
          ),
        ));
  }
}
