import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'promotion_products_coordinator.dart';
import 'promotion_products_server.dart';

enum PromotionProductsStatus { loading, ready, error }

/// Cafés de uma promoção (022-A R9): linhas com "+" (carrinho do servidor) e toque nos detalhes.
class PromotionProductsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  PromotionProductsViewModel({
    required PromotionProductsServer server,
    required PromotionProductsCoordinator coordinator,
    required this.promotion,
    required CartStore cartStore,
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore {
    _cart.addListener(notifyListeners);
  }

  final PromotionProductsServer _server;
  final PromotionProductsCoordinator _coordinator;
  final CartStore _cart;
  final Promotion promotion;

  PromotionProductsStatus _status = PromotionProductsStatus.loading;
  String _errorMessage = '';
  List<Product> _items = const [];

  PromotionProductsStatus get status => _status;
  List<Product> get items => _items;

  Future<void> load() async {
    _status = PromotionProductsStatus.loading;
    notifyListeners();
    final error = await runBlocking(
        InterScreenTexts.promotionProductsLoad, () => _server.products(promotion.id), (List<Product> list) {
      _items = list;
      _status = PromotionProductsStatus.ready;
      notifyListeners();
    });
    if (error != null) {
      _errorMessage = ErrorCatalog.resolve(error).title;
      _status = PromotionProductsStatus.error;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
    if (action == InterScreenAction.goMenu || action == InterScreenAction.goHome) _coordinator.back();
  }

  Future<void> addToCart(Product p) async {
    if (!p.isAvailable) return;
    final error = await _cart.add(p);
    _coordinator.showMessage(error == null
        ? AppMessageFactory.success('${p.name} (M) adicionado à sacola.')
        : AppMessageFactory.error(error));
  }

  void openProduct(Product p) => _coordinator.goToProductDetail(p.id);

  void back() => _coordinator.back();

  void openCartPanel() => _coordinator.openCartPanel();

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.back(title: promotion.title, onBack: back)
      .withBag(ActionButtonFactory.bag(count: _cart.count, onPressed: openCartPanel));

  /// "Use o cupom LEVE2 no pagamento."
  String? get hint => promotion.couponCode == null ? null : 'Use o cupom ${promotion.couponCode} no pagamento.';

  List<ProductListTileViewModel> get tiles => [
        for (final p in _items)
          ProductListTileFactory.make(
            title: p.name,
            subtitle: p.subtitle,
            priceLabel: 'a partir de ${Formatters.money(p.fromPrice)}',
            rating: p.reviewCount > 0 ? p.rating : null,
            imageSource: p.imageUrl,
            onTap: () => openProduct(p),
            onAdd: () => addToCart(p),
          ),
      ];

  StateViewViewModel? get contentState {
    if (_status == PromotionProductsStatus.loading) return null;
    if (_status == PromotionProductsStatus.error) return StateViewFactory.error(message: _errorMessage, onRetry: load);
    if (_items.isNotEmpty) return null;
    return StateViewFactory.empty(title: 'Nenhum café desta promoção está disponível agora.', actionLabel: 'Voltar', onAction: back);
  }

  @override
  void dispose() {
    _cart.removeListener(notifyListeners);
    super.dispose();
  }
}
