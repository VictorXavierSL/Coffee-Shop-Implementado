import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/notifications/notification_destinations.dart';
import '../../app/session_expired.dart';

abstract interface class NotificationsCoordinator {
  /// Abre o assunto: detalhamento, Pix ou avaliação do pedido.
  Future<void> open(AppNotification notification);
  void close();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultNotificationsCoordinator implements NotificationsCoordinator {
  @override
  Future<void> open(AppNotification notification) => NotificationDestinations.open(notification);

  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
