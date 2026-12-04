import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'courier_home_coordinator.dart';
import 'courier_home_server.dart';
import 'courier_home_view.dart';
import 'courier_home_view_model.dart';

abstract final class CourierHomeFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return CourierHomeView(
      viewModel: CourierHomeViewModel(
        server: DefaultCourierHomeServer(courier: deps.courierRepository, auth: deps.authRepository),
        coordinator: DefaultCourierHomeCoordinator(),
        location: deps.locationSource,
        pending: deps.pendingMarks,
      ),
    );
  }
}
