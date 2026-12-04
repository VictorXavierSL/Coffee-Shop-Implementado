import 'package:core/core.dart';

abstract interface class AdminCategoriesServer {
  Future<List<AdminCategory>> categories();

  /// Cria ([id] nulo) ou renomeia. Nome repetido → `409`.
  Future<AdminCategory> save(String name, {String? id});
}

class DefaultAdminCategoriesServer implements AdminCategoriesServer {
  DefaultAdminCategoriesServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<List<AdminCategory>> categories() => _operation.categories();

  @override
  Future<AdminCategory> save(String name, {String? id}) => _operation.saveCategory(name, id: id);
}
