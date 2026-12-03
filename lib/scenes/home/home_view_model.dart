import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/safe_change_notifier.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'home_coordinator.dart';
import 'home_server.dart';

enum HomeStatus { loading, ready, error }

/// Área do loading compacto da grade (trocar categoria ou buscar, spec 004 FR-002).
const homeGridArea = 'grid';

class HomeViewModel extends ChangeNotifier
    with SafeChangeNotifier, InterScreenController {
  HomeViewModel({
    required HomeServer server,
    required HomeCoordinator coordinator,
    required CartStore cartStore,
    required FavoritesStore favoritesStore,
    required ThemeController themeController,
    this.searchDebounce = const Duration(milliseconds: 300),
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore,
        _favorites = favoritesStore,
        _theme = themeController {
    _cart.addListener(notifyListeners);
    _favorites.addListener(notifyListeners);
    _theme.addListener(notifyListeners);
  }

  final HomeServer _server;
  final HomeCoordinator _coordinator;
  final CartStore _cart;
  final FavoritesStore _favorites;
  final ThemeController _theme;
  final Duration searchDebounce;

  HomeStatus _status = HomeStatus.loading;
  String _errorMessage = '';
  User? _user;
  List<ProductCategory> _categories = const [];
  Promotion? _promotion;
  List<Product> _products = const [];
  int _selectedCategory = 0;
  String _query = '';
  CoffeeTab _tab = CoffeeTab.home;
  Timer? _debounce;

  HomeStatus get status => _status;

  /// Loading compacto na grade (categoria ou busca).
  bool get isRefreshing => isCompactLoading(homeGridArea);
  CoffeeTab get tab => _tab;
  String get query => _query;
  List<Product> get products => _products;

  List<Product> get visibleProducts => _tab == CoffeeTab.favorites
      ? _products.where((p) => _favorites.contains(p.id)).toList()
      : _products;

  String get locationLabel => _user?.address?.title ?? 'Definir endereço';

  String? get _selectedCategoryId =>
      _selectedCategory == 0 ? null : _categories[_selectedCategory - 1].id;

  // ------------------------------------------------------------- ações

  /// Primeira carga: "Preparando seu cardápio…" em tela inteira (spec 004).
  Future<void> load() async {
    _status = HomeStatus.loading;
    notifyListeners();
    final error =
        await runBlocking(InterScreenTexts.homeFirstLoad, _server.load, _apply);
    if (error != null) {
      _errorMessage = ErrorCatalog.resolve(error).title;
      _status = HomeStatus.error;
      notifyListeners();
    }
  }

  void _apply(HomeData data) {
    _user = data.user;
    _categories = data.categories;
    _promotion = data.promotions.isEmpty ? null : data.promotions.first;
    _products = data.products;
    _status = HomeStatus.ready;
    notifyListeners();
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
  }

  void selectCategory(int index) {
    if (index == _selectedCategory) return;
    _selectedCategory = index;
    notifyListeners();
    _reloadProducts();
  }

  void onSearchChanged(String value) {
    _query = value;
    _debounce?.cancel();
    _debounce = Timer(searchDebounce, _reloadProducts);
  }

  void openProduct(Product product) =>
      _coordinator.goToProductDetail(product.id);

  void addToCart(Product product) {
    if (!product.isAvailable) {
      _coordinator.showMessage(
          AppMessageFactory.error('${product.name} está indisponível.'));
      return;
    }
    _cart.add(product);
    _coordinator.showMessage(
        AppMessageFactory.success('${product.name} (M) adicionado à sacola.'));
  }

  void selectTab(CoffeeTab tab) {
    switch (tab) {
      case CoffeeTab.bag:
        _coordinator.goToOrder();
      case CoffeeTab.notifications:
        _coordinator.showMessage(
            AppMessageFactory.info('Nenhuma notificação por enquanto.'));
      case CoffeeTab.home:
      case CoffeeTab.favorites:
        _tab = tab;
        notifyListeners();
    }
  }

  void openFilters() => _coordinator.showMessage(
        AppMessageFactory.info('Filtros avançados chegam na próxima versão.'),
      );

  void toggleTheme() => _theme.toggle();

  Future<void> logout() async {
    await _server.logout();
    _cart.clear();
    _coordinator.goToLogin();
  }

  /// Categoria ou busca: loading compacto só na grade; a busca mais nova vence.
  Future<void> _reloadProducts() async {
    final error = await runCompact(
      homeGridArea,
      () => _server.products(categoryId: _selectedCategoryId, query: _query),
      (List<Product> list) {
        _products = list;
        notifyListeners();
      },
    );
    if (error != null) {
      _coordinator.showMessage(
          AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
  }

  // ------------------------------------- ViewModels dos componentes do DS

  late final AppTextFieldViewModel searchField =
      AppTextFieldFactory.search(onChanged: onSearchChanged);

  ActionButtonViewModel get filterButton =>
      ActionButtonFactory.filter(onPressed: openFilters);

  ActionButtonViewModel get themeButton => ActionButtonFactory.heroIcon(
        icon: _theme.isDark
            ? Icons.light_mode_outlined
            : Icons.dark_mode_outlined,
        semanticLabel: _theme.isDark ? 'Usar tema claro' : 'Usar tema escuro',
        onPressed: toggleTheme,
      );

  ActionButtonViewModel get logoutButton => ActionButtonFactory.heroIcon(
        icon: Icons.logout_rounded,
        semanticLabel: 'Sair da conta',
        onPressed: logout,
      );

  PromoBannerViewModel? get promoBanner => _promotion == null
      ? null
      : PromoBannerFactory.make(
          tag: _promotion!.tag,
          title: _promotion!.title,
          imageSource: _promotion!.imageUrl,
        );

  CategoryTabsViewModel get categoryTabs => CategoryTabsFactory.make(
        labels: ['Todos', ..._categories.map((c) => c.name)],
        selectedIndex: _selectedCategory,
        onSelected: selectCategory,
      );

  List<ProductCardViewModel> get productCards => [
        for (final p in visibleProducts)
          p.isAvailable
              ? ProductCardFactory.make(
                  title: p.name,
                  subtitle: p.subtitle,
                  priceLabel: Formatters.money(p.displayPrice),
                  rating: p.rating,
                  imageSource: p.imageUrl,
                  onTap: () => openProduct(p),
                  onAdd: () => addToCart(p),
                )
              : ProductCardFactory.unavailable(
                  title: p.name,
                  subtitle: 'Indisponível',
                  priceLabel: Formatters.money(p.displayPrice),
                  rating: p.rating,
                  imageSource: p.imageUrl,
                  onTap: () => openProduct(p),
                ),
      ];

  BottomNavBarViewModel get bottomNav => BottomNavBarFactory.coffeeShop(
        selected: _tab,
        bagCount: _cart.count,
        onSelected: selectTab,
      );

  /// `null` quando há produtos para mostrar.
  /// Erros de tela inteira e o loading ficam com o host das inter telas (spec 004).
  StateViewViewModel? get contentState {
    if (_status == HomeStatus.loading) return null;
    if (_status == HomeStatus.error) {
      return StateViewFactory.error(
          message: _errorMessage, onAnimatedRetry: _retryLoad);
    }
    if (visibleProducts.isNotEmpty) return null;
    return _tab == CoffeeTab.favorites
        ? StateViewFactory.empty(
            title: 'Nenhum favorito ainda',
            message:
                'Toque no coração na página de um café para salvá-lo aqui.',
          )
        : StateViewFactory.empty(
            title: 'Nenhum café encontrado',
            message: 'Tente outra categoria ou outro termo de busca.',
          );
  }

  Future<bool> _retryLoad() async {
    await load();
    return _status == HomeStatus.ready;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cart.removeListener(notifyListeners);
    _favorites.removeListener(notifyListeners);
    _theme.removeListener(notifyListeners);
    super.dispose();
  }
}
