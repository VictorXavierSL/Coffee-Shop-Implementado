import 'package:core/core.dart';

abstract interface class AdminExtrasServer {
  Future<List<AdminExtra>> extras();

  /// Cria ([id] nulo) ou edita (nome, preço, custo, limite, disponível).
  Future<AdminExtra> save(Json body, {String? id});
}

class DefaultAdminExtrasServer implements AdminExtrasServer {
  DefaultAdminExtrasServer({required AdminOperationRepository operation}) : _operation = operation;
  final AdminOperationRepository _operation;

  @override
  Future<List<AdminExtra>> extras() => _operation.extras();

  @override
  Future<AdminExtra> save(Json body, {String? id}) => _operation.saveExtra(body, id: id);
}
