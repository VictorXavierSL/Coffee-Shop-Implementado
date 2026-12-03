import 'package:core/core.dart';

import '../../app/app_navigator.dart';
import '../legal_document/legal_document_factory.dart';
import '../login/login_factory.dart';

abstract interface class TermsAcceptanceCoordinator {
  void openDocument(LegalType type);
  void accepted(User user);
  void loggedOut();
}

class DefaultTermsAcceptanceCoordinator implements TermsAcceptanceCoordinator {
  DefaultTermsAcceptanceCoordinator({required this.onAccepted});

  /// Pós-login: segue a fila do `PostLoginRouter`. Por cima (sessão em uso): fecha com `true`.
  final void Function(User user) onAccepted;

  @override
  void openDocument(LegalType type) => AppNavigator.push<void>(LegalDocumentFactory.make(type));

  @override
  void accepted(User user) => onAccepted(user);

  @override
  void loggedOut() => AppNavigator.resetTo(LoginFactory.make());
}
