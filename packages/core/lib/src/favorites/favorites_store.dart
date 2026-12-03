import 'package:flutter/foundation.dart';

import '../repositories/repositories.dart';

/// Favoritos da conta (006 US3), Observer como o `CartStore`.
///
/// Com [repository], os ids vêm do servidor ([load]) e cada toque grava com **atualização
/// otimista**: o coração muda na hora e, se a gravação falhar, volta ao que era e [toggle]
/// devolve `false` (a tela mostra "Não foi possível salvar o favorito."). Sem repositório
/// (testes antigos), fica só em memória. O logout chama [clear].
class FavoritesStore extends ChangeNotifier {
  FavoritesStore({FavoritesRepository? repository}) : _repository = repository;

  final FavoritesRepository? _repository;
  final Set<String> _ids = {};

  Set<String> get ids => Set.unmodifiable(_ids);

  bool contains(String productId) => _ids.contains(productId);

  /// Carrega os favoritos da conta. Falha → mantém o que havia e repassa o erro.
  Future<void> load() async {
    final repository = _repository;
    if (repository == null) return;
    final products = await repository.list();
    _ids
      ..clear()
      ..addAll(products.map((p) => p.id));
    notifyListeners();
  }

  /// Passa a ter exatamente [productIds] (lista já lida do servidor, ex.: a tela de Favoritos).
  void replaceAll(Iterable<String> productIds) {
    _ids
      ..clear()
      ..addAll(productIds);
    notifyListeners();
  }

  /// Favorita ou desfavorita. Devolve `false` se o servidor recusou (o estado volta).
  Future<bool> toggle(String productId) async {
    final adding = !_ids.contains(productId);
    adding ? _ids.add(productId) : _ids.remove(productId);
    notifyListeners();
    final repository = _repository;
    if (repository == null) return true;
    try {
      adding ? await repository.add(productId) : await repository.remove(productId);
      return true;
    } catch (_) {
      adding ? _ids.remove(productId) : _ids.add(productId);
      notifyListeners();
      return false;
    }
  }

  /// Logout: esquece os favoritos da conta anterior.
  void clear() {
    if (_ids.isEmpty) return;
    _ids.clear();
    notifyListeners();
  }
}
