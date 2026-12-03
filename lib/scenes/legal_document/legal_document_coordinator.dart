import '../../app/app_navigator.dart';

abstract interface class LegalDocumentCoordinator {
  void close();
}

class DefaultLegalDocumentCoordinator implements LegalDocumentCoordinator {
  @override
  void close() => AppNavigator.pop<void>();
}
