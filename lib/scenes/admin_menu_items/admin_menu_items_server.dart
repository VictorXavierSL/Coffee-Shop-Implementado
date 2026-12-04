import 'package:core/core.dart';

abstract interface class AdminMenuItemsServer {
  /// `GET /admin/products` (todas as situações) e `GET /admin/categories`.
  Future<(List<AdminProduct>, List<AdminCategory>)> load();
}

class DefaultAdminMenuItemsServer implements AdminMenuItemsServer {
  DefaultAdminMenuItemsServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<(List<AdminProduct>, List<AdminCategory>)> load() async => (await _operation.products(), await _operation.categories());
}
