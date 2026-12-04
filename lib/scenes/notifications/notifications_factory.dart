import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'notifications_coordinator.dart';
import 'notifications_server.dart';
import 'notifications_view.dart';
import 'notifications_view_model.dart';

abstract final class NotificationsFactory {
  static Widget make() {
    final deps = AppDependencies.instance;
    return SoundZone(
        local: SoundLocal.catalogo,
        child: NotificationsView(
          viewModel: NotificationsViewModel(
            server: DefaultNotificationsServer(repository: deps.notificationRepository),
            coordinator: DefaultNotificationsCoordinator(),
            onReadChanged: deps.notificationPoller.poll,
          ),
        ));
  }
}
