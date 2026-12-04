import 'package:core/core.dart';

/// Tudo o que a Home precisa na primeira carga.
class HomeData {
  const HomeData({
    required this.user,
    required this.categories,
    required this.promotions,
    required this.products,
  });

  final User user;
  final List<ProductCategory> categories;
  final List<Promotion> promotions;
  final List<Product> products;
}

abstract interface class HomeServer {
  /// `GET /me` + `GET /categories` + `GET /promotions` + `GET /products`.
  Future<HomeData> load();

  /// `GET /me` de novo (depois do perfil: nome e foto podem ter mudado, 010).
  Future<User> me();

  /// `GET /products?categoryId=` (a busca por texto mudou para a tela de busca, 031 FR-015).
  Future<List<Product>> products({String? categoryId});

  /// `GET /me/recommendation`; `null` no `204` (006 R6).
  Future<Recommendation?> recommendation();

  /// `POST /auth/logout` e limpeza do que é da conta no aparelho (histórico de buscas, 031 R6).
  Future<void> logout();
}

class DefaultHomeServer implements HomeServer {
  DefaultHomeServer({
    required CatalogRepository catalogRepository,
    required AuthRepository authRepository,
    SearchHistoryStore? searchHistory,
  })  : _catalog = catalogRepository,
        _auth = authRepository,
        _history = searchHistory;

  final CatalogRepository _catalog;
  final AuthRepository _auth;
  final SearchHistoryStore? _history;

  @override
  Future<HomeData> load() async {
    final user = _auth.currentUser ?? await _auth.me();
    final results = await Future.wait<Object>([
      _catalog.categories(),
      _catalog.promotions(),
      _catalog.products(),
    ]);
    return HomeData(
      user: user,
      categories: results[0] as List<ProductCategory>,
      promotions: results[1] as List<Promotion>,
      products: results[2] as List<Product>,
    );
  }

  @override
  Future<User> me() => _auth.me();

  @override
  Future<List<Product>> products({String? categoryId}) => _catalog.products(categoryId: categoryId);

  @override
  Future<Recommendation?> recommendation() => _catalog.recommendation();

  @override
  Future<void> logout() async {
    try {
      await _history?.clear();
    } catch (_) {
      // O histórico é só do aparelho; uma falha aqui não impede o logout.
    }
    await _auth.logout();
  }
}
