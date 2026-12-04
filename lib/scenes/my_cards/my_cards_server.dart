import 'package:core/core.dart';

abstract interface class MyCardsServer {
  /// `GET /me/cards`.
  Future<List<SavedCard>> list();

  /// `DELETE /me/cards/{id}` (011-B).
  Future<void> remove(String id);
}

class DefaultMyCardsServer implements MyCardsServer {
  DefaultMyCardsServer({required CardRepository repository}) : _repository = repository;
  final CardRepository _repository;

  @override
  Future<List<SavedCard>> list() => _repository.list();

  @override
  Future<void> remove(String id) => _repository.remove(id);
}
