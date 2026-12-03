import 'package:core/core.dart';

abstract interface class FavoritesServer {
  /// `GET /me/favorites` (do mais recente), inclusive cafés fora da grade da Home (006 R5).
  Future<List<Product>> favorites();
}

class DefaultFavoritesServer implements FavoritesServer {
  DefaultFavoritesServer({required FavoritesRepository repository}) : _repository = repository;

  final FavoritesRepository _repository;

  @override
  Future<List<Product>> favorites() => _repository.list();
}
