import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'favorites_coordinator.dart';
import 'favorites_server.dart';

enum FavoritesStatus { loading, ready, error }

/// Favoritos da conta (006 US3, prévia 04): lista com coração; desfavoritar tira da lista na
/// hora (o `FavoritesStore` desfaz se o servidor recusar).
class FavoritesViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  FavoritesViewModel({
    required FavoritesServer server,
    required FavoritesCoordinator coordinator,
    this.isTab = false,
    required FavoritesStore favoritesStore,
    CartStore? cartStore,
  })  : _server = server,
        _coordinator = coordinator,
        _store = favoritesStore,
        _cart = cartStore {
    _store.addListener(notifyListeners);
    _cart?.addListener(notifyListeners);
  }

  final FavoritesServer _server;
  final FavoritesCoordinator _coordinator;
  final FavoritesStore _store;

  /// Para o número da sacola no topo (fora da aba, 007 D-C).
  final CartStore? _cart;

  FavoritesStatus _status = FavoritesStatus.loading;
  String _errorMessage = '';
  List<Product> _items = const [];

  FavoritesStatus get status => _status;

  /// Só os que continuam favoritos (o coração pode ter mudado nos detalhes).
  List<Product> get visible => _items.where((p) => _store.contains(p.id)).toList();

  /// "Buscando seus favoritos…" em tela inteira (004).
  Future<void> load() async {
    _status = FavoritesStatus.loading;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.favoritesLoad, _server.favorites, (List<Product> list) {
      _items = list;
      // O servidor é a fonte: o store passa a ter exatamente estes ids.
      _store.replaceAll(list.map((p) => p.id));
      _status = FavoritesStatus.ready;
      notifyListeners();
    });
    if (error != null) {
      _errorMessage = ErrorCatalog.resolve(error).title;
      _status = FavoritesStatus.error;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
    if (action == InterScreenAction.goMenu || action == InterScreenAction.goHome) _coordinator.back();
  }

  Future<void> unfavorite(Product p) async {
    final ok = await _store.toggle(p.id);
    if (!ok) _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.favoriteFailed));
  }

  void openProduct(Product p) => _coordinator.goToProductDetail(p.id);

  void back() => _coordinator.back();

  // ------------------------------------- ViewModels dos componentes do DS

  /// Aba da barra inferior: só o título (a barra faz a navegação).
  final bool isTab;

  void openCartPanel() => _coordinator.openCartPanel();

  /// Fora da aba, a sacola no topo abre o painel (007 D-C).
  TopBarViewModel get topBar => isTab
      ? TopBarFactory.title(title: 'Favoritos')
      : TopBarFactory.back(title: 'Favoritos', onBack: back)
          .withBag(ActionButtonFactory.bag(count: _cart?.count ?? 0, onPressed: openCartPanel));

  List<ProductListTileViewModel> get tiles => [
        for (final p in visible)
          p.isAvailable
              ? ProductListTileFactory.make(
                  title: p.name,
                  subtitle: p.subtitle,
                  priceLabel: 'a partir de ${Formatters.money(p.fromPrice)}',
                  rating: p.reviewCount > 0 ? p.rating : null,
                  imageSource: p.imageUrl,
                  isFavorite: true,
                  onTap: () => openProduct(p),
                  onFavorite: () => unfavorite(p),
                )
              : ProductListTileFactory.unavailable(
                  title: p.name,
                  subtitle: p.subtitle,
                  rating: p.reviewCount > 0 ? p.rating : null,
                  imageSource: p.imageUrl,
                  isFavorite: true,
                  onTap: () => openProduct(p),
                  onFavorite: () => unfavorite(p),
                ),
      ];

  StateViewViewModel? get contentState {
    if (_status == FavoritesStatus.loading) return null;
    if (_status == FavoritesStatus.error) return StateViewFactory.error(message: _errorMessage, onRetry: load);
    if (visible.isNotEmpty) return null;
    return StateViewFactory.empty(
      title: 'Nenhum favorito',
      message: 'Explore o cardápio e toque no coração.',
      actionLabel: 'Ver cardápio',
      onAction: back,
    );
  }

  @override
  void dispose() {
    _store.removeListener(notifyListeners);
    _cart?.removeListener(notifyListeners);
    super.dispose();
  }
}
