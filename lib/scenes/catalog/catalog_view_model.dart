import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'catalog_coordinator.dart';
import 'catalog_server.dart';

/// Áreas do loading compacto: a lista (troca de categoria) e a próxima página.
const catalogListArea = 'list';
const catalogMoreArea = 'more';

enum CatalogStatus { loading, ready, error }

/// Catálogo completo (031 US3): categorias do servidor, total e lista paginada. Aberto pelo
/// "Ver todos" ou pelo filtro já com [initialCategoryId]; categoria que sumiu volta a "Todos".
class CatalogViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  CatalogViewModel({
    required CatalogServer server,
    required CatalogCoordinator coordinator,
    this.isTab = false,
    required CartStore cartStore,
    String? initialCategoryId,
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore,
        _initialCategoryId = initialCategoryId {
    _cart.addListener(notifyListeners);
  }

  @override
  void dispose() {
    _cart.removeListener(notifyListeners);
    super.dispose();
  }

  final CatalogServer _server;
  final CatalogCoordinator _coordinator;
  final CartStore _cart;
  final String? _initialCategoryId;

  CatalogStatus _status = CatalogStatus.loading;
  String _errorMessage = '';
  List<ProductCategory> _categories = const [];
  int _selected = 0;
  List<Product> _items = const [];
  int _total = 0;
  int? _nextOffset;

  CatalogStatus get status => _status;
  List<Product> get items => _items;
  int get total => _total;
  bool get isRefreshing => isCompactLoading(catalogListArea);
  bool get isLoadingMore => isCompactLoading(catalogMoreArea);
  String? get selectedCategoryId => _selected == 0 ? null : _categories[_selected - 1].id;

  String get totalLabel => _total == 1 ? '1 café' : '$_total cafés';

  Future<void> load() async {
    _status = CatalogStatus.loading;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.catalogLoad, () async {
      final categories = await _server.categories();
      final index = categories.indexWhere((c) => c.id == _initialCategoryId);
      final selected = index < 0 ? 0 : index + 1;
      final page = await _server.page(categoryId: selected == 0 ? null : categories[selected - 1].id);
      return (categories, selected, page);
    }, (value) {
      final (categories, selected, page) = value;
      _categories = categories;
      _selected = selected;
      _applyPage(page);
      _status = CatalogStatus.ready;
      notifyListeners();
    });
    if (error != null) {
      _errorMessage = ErrorCatalog.resolve(error).title;
      _status = CatalogStatus.error;
      notifyListeners();
    }
  }

  void _applyPage(ProductPage page) {
    _items = page.items;
    _total = page.total;
    _nextOffset = page.nextOffset;
  }

  Future<void> selectCategory(int index) async {
    if (index == _selected) return;
    _selected = index;
    notifyListeners();
    final error = await runCompact(catalogListArea, () => _server.page(categoryId: selectedCategoryId), (ProductPage p) {
      _applyPage(p);
      notifyListeners();
    });
    if (error != null) _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
  }

  Future<void> loadMore() async {
    final offset = _nextOffset;
    if (offset == null || isLoadingMore || isRefreshing) return;
    final error = await runCompact(
      catalogMoreArea,
      () => _server.page(categoryId: selectedCategoryId, offset: offset),
      (ProductPage p) {
        _items = [..._items, ...p.items];
        _nextOffset = p.nextOffset;
        notifyListeners();
      },
    );
    if (error != null) _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
    if (action == InterScreenAction.goMenu || action == InterScreenAction.goHome) _coordinator.back();
  }

  void back() => _coordinator.back();

  void openProduct(Product p) => _coordinator.goToProductDetail(p.id);

  /// "+": grava no carrinho da conta (007); erro → mensagem curta (research R11).
  Future<void> addToCart(Product p) async {
    if (!p.isAvailable) return;
    final error = await _cart.add(p);
    _coordinator.showMessage(error == null
        ? AppMessageFactory.success('${p.name} (M) adicionado à sacola.')
        : AppMessageFactory.error(error));
  }

  void openCartPanel() => _coordinator.openCartPanel();

  // ------------------------------------- ViewModels dos componentes do DS

  /// Aba da barra inferior: só o título (a barra faz a navegação).
  final bool isTab;

  /// Fora da aba, a sacola no topo abre o painel (007 D-C); na aba, a barra inferior já mostra a sacola.
  TopBarViewModel get topBar => isTab
      ? TopBarFactory.title(title: 'Catálogo')
      : TopBarFactory.back(title: 'Catálogo', onBack: back)
          .withBag(ActionButtonFactory.bag(count: _cart.count, onPressed: openCartPanel));

  CategoryTabsViewModel get categoryTabs => CategoryTabsFactory.make(
        labels: ['Todos', ..._categories.map((c) => c.name)],
        selectedIndex: _selected,
        onSelected: selectCategory,
      );

  List<ProductListTileViewModel> get tiles => [
        for (final p in _items)
          p.isAvailable
              ? ProductListTileFactory.make(
                  title: p.name,
                  subtitle: p.subtitle,
                  priceLabel: 'a partir de ${Formatters.money(p.fromPrice)}',
                  rating: p.reviewCount > 0 ? p.rating : null,
                  imageSource: p.imageUrl,
                  heroTag: 'product-${p.id}', // 013
                  onTap: () => openProduct(p),
                  onAdd: () => addToCart(p),
                )
              : ProductListTileFactory.unavailable(
                  title: p.name,
                  subtitle: p.subtitle,
                  rating: p.reviewCount > 0 ? p.rating : null,
                  imageSource: p.imageUrl,
                  heroTag: 'product-${p.id}', // 013
                  onTap: () => openProduct(p),
                ),
      ];

  StateViewViewModel? get contentState {
    if (_status == CatalogStatus.loading) return null;
    if (_status == CatalogStatus.error) return StateViewFactory.error(message: _errorMessage, onRetry: load);
    if (_items.isNotEmpty || isRefreshing) return null;
    return StateViewFactory.empty(
      title: InterScreenTexts.emptyCategory,
      actionLabel: 'Ver todos',
      onAction: () => selectCategory(0),
    );
  }
}
