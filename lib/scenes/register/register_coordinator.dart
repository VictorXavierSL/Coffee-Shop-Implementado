import 'package:core/core.dart';
import 'package:design_system/design_system.dart';

import '../../app/app_navigator.dart';
import '../../app/post_login_router.dart';
import '../legal_document/legal_document_factory.dart';

abstract interface class RegisterCoordinator {
  void registered(User user);
  void openDocument(LegalType type);
  void back();
  void showError(String message);
}

class DefaultRegisterCoordinator implements RegisterCoordinator {
  @override
  void registered(User user) => PostLoginRouter.continueWith(user);

  @override
  void openDocument(LegalType type) => AppNavigator.push<void>(LegalDocumentFactory.make(type));

  @override
  void back() => AppNavigator.pop<void>();

  @override
  void showError(String message) => AppNavigator.showAppMessage(AppMessageFactory.error(message));
}
