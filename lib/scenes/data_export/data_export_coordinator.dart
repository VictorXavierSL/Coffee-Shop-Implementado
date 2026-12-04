import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';

abstract interface class DataExportCoordinator {
  void close();
  void showMessage(AppMessageViewModel message);
  void sessionExpired();
}

class DefaultDataExportCoordinator implements DataExportCoordinator {
  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();
}
