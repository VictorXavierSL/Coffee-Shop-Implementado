import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/recommendation_lottery.dart';
import '../../app/notifications/notification_poller.dart';
import '../../app/safe_change_notifier.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../profile/profile_coordinator.dart';
import 'home_coordinator.dart';
import 'home_server.dart';

enum HomeStatus { loading, ready, error }

/// Área do loading compacto da grade (trocar categoria, spec 004 FR-002).
const homeGridArea = 'grid';

class HomeViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  HomeViewModel({
    required HomeServer server,
    required HomeCoordinator coordinator,
    required CartStore cartStore,
    required FavoritesStore favoritesStore,
    required ThemeController themeController,
    RecommendationLottery? lottery,
    Listenable? menuRequests,
    NotificationPoller? notificationPoller,
    ImageProvider? Function(String? avatarUrl)? imageFor,
  })  : _server = server,
        _imageFor = imageFor ?? ((_) => null),
        _notifications = notificationPoller,
        _menuRequests = menuRequests,
        _coordinator = coordinator,
        _cart = cartStore,
        _favorites = favoritesStore,
        _theme = themeController,
        _lottery = lottery {
    _cart.addListener(notifyListeners);
    _favorites.addListener(notifyListeners);
    _theme.addListener(notifyListeners);
    _menuRequests?.addListener(_showMenu);
    // 020: o contador da aba "Notificações" começa com a Home (sessão ativa).
    _notifications?.unread.addListener(notifyListeners);
    _notifications?.hold();
  }

  final NotificationPoller? _notifications;
  final ImageProvider? Function(String? avatarUrl) _imageFor;

  /// "Voltar ao cardápio": a Home volta na aba Início.
  final Listenable? _menuRequests;
  void _showMenu() => selectTab(CoffeeTab.home);

  final HomeServer _server;
  final HomeCoordinator _coordinator;
  final CartStore _cart;
  final FavoritesStore _favorites;
  final ThemeController _theme;

  /// `null` = sem popup (testes antigos).
  final RecommendationLottery? _lottery;

  HomeStatus _status = HomeStatus.loading;
  String _errorMessage = '';
  User? _user;
  List<ProductCategory> _categories = const [];
  Promotion? _promotion;
  List<Product> _products = const [];
  int _selectedCategory = 0;

  // Abas da barra inferior (Início, Catálogo, Favoritos): a barra fica fixa e só o conteúdo troca.
  CoffeeTab _tab = CoffeeTab.home;
  String? _catalogCategoryId;
  int _catalogRequest = 0;
  int _favoritesRequest = 0;

  HomeStatus get status => _status;

  /// Loading compacto na grade (categoria).
  bool get isRefreshing => isCompactLoading(homeGridArea);
  List<Product> get products => _products;

  /// Aba visível (só Início, Catálogo ou Favoritos; Sacola e Notificações não são abas).
  CoffeeTab get tab => _tab;

  /// Categoria com que o catálogo abre (filtro e "Ver todos").
  String? get catalogCategoryId => _catalogCategoryId;

  /// Muda quando o catálogo deve abrir de novo (outra categoria).
  int get catalogRequest => _catalogRequest;

  /// Muda a cada vez que a aba Favoritos é aberta (a lista é relida do servidor).
  int get favoritesRequest => _favoritesRequest;

  String get locationLabel => _user?.address?.title ?? 'Definir endereço';

  String? get _selectedCategoryId => _selectedCategory == 0 ? null : _categories[_selectedCategory - 1].id;

  // ------------------------------------------------------------- ações

  /// Primeira carga: "Preparando seu cardápio…" em tela inteira (spec 004).
  Future<void> load() async {
    _status = HomeStatus.loading;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.homeFirstLoad, _server.load, _apply);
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
    _afterReady();
  }

  /// Depois da Home pronta, em segundo plano: favoritos da conta (006 R5) e a indicação do dia
  /// (006 R7). Falhas aqui são silenciosas (a Home já está na tela).
  void _afterReady() {
    _favorites.load().catchError((Object _) {});
    // Carrinho da conta (007 D-A): o número da sacola vem do servidor.
    _cart.refresh().catchError((Object _) => _cart.cart);
    _drawRecommendation();
  }

  Future<void> _drawRecommendation() async {
    final lottery = _lottery;
    if (lottery == null || !lottery.claim()) return;
    final Recommendation? rec;
    try {
      rec = await _server.recommendation();
    } catch (_) {
      return;
    }
    if (rec == null || isDisposed || _status != HomeStatus.ready || isBlockingLoading) return;
    if (!lottery.wins(rec.chance)) return;
    final product = rec.product;
    _coordinator.showRecommendation((close) => RecommendationDialogFactory.make(
          productName: product.name,
          basedOn: rec!.reason == RecommendationReason.yourOrders ? rec.basedOnName : null,
          relation: rec.relation,
          imageSource: product.imageUrl,
          onView: () {
            close();
            openProduct(product);
          },
          onDismiss: close,
        ));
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

  /// A barra da Home abre a busca (031 FR-015); "Ver catálogo" na busca volta e abre a aba.
  Future<void> openSearch({Rect? barRect}) async {
    final wantsCatalog = await _coordinator.goToSearch(barRect: barRect);
    if (wantsCatalog) _showCatalog(null);
  }

  /// Filtro e "Ver todos": aba Catálogo já filtrada pela categoria escolhida (031 R9).
  void openCatalog() => _showCatalog(_selectedCategoryId);

  void _showCatalog(String? categoryId) {
    _catalogCategoryId = categoryId;
    _catalogRequest++;
    _tab = CoffeeTab.catalog;
    notifyListeners();
  }

  void openProduct(Product product) => _coordinator.goToProductDetail(product.id);

  /// "+" do card: grava no carrinho da conta (007); erro → mensagem curta (research R11).
  Future<void> addToCart(Product product) async {
    if (!product.isAvailable) {
      _coordinator.showMessage(AppMessageFactory.error('${product.name} está indisponível.'));
      return;
    }
    final error = await _cart.add(product);
    _coordinator.showMessage(error == null
        ? AppMessageFactory.success('${product.name} (M) adicionado à sacola.')
        : AppMessageFactory.error(error));
  }

  /// Ícone da sacola no topo (007 D-C).
  void openCartPanel() => _coordinator.openCartPanel();

  void selectTab(CoffeeTab tab) {
    switch (tab) {
      case CoffeeTab.home:
      case CoffeeTab.catalog:
        if (_tab == tab) return;
        _tab = tab;
        notifyListeners();
      case CoffeeTab.favorites:
        if (_tab != tab) _favoritesRequest++;
        _tab = tab;
        notifyListeners();
      case CoffeeTab.bag:
        _coordinator.goToOrder();
      case CoffeeTab.notifications:
        // 020 A-1: a aba abre a lista (não é uma aba de conteúdo, como a Sacola).
        _coordinator.goToNotifications();
    }
  }

  void toggleTheme() => _theme.toggle();

  /// Foto no topo (010 R1): abre o perfil; na volta, busca nome e foto e faz o que ele pediu.
  Future<void> openProfile() async {
    final exit = await _coordinator.goToProfile();
    try {
      _user = await _server.me();
      notifyListeners();
    } on ApiException catch (_) {
      // Sem problema: a Home continua com o que já tinha.
    }
    switch (exit) {
      case ProfileExit.logout:
        await logout();
      case ProfileExit.favorites:
        selectTab(CoffeeTab.favorites);
      case ProfileExit.catalog:
        selectTab(CoffeeTab.home);
      case null:
        break;
    }
  }

  AvatarViewModel get avatar => AvatarViewModel(
        initials: AvatarFactory.initialsOf(_user?.name ?? ''),
        image: _imageFor(_user?.avatarUrl),
        size: AvatarSize.small,
        semanticLabel: 'Abrir meu perfil',
      );

  Future<void> logout() async {
    await _server.logout();
    _notifications?.stop();
    _cart.clear();
    _favorites.clear();
    _coordinator.goToLogin();
  }

  /// Categoria: loading compacto só na grade; o pedido mais novo vence.
  Future<void> _reloadProducts() async {
    final error = await runCompact(
      homeGridArea,
      () => _server.products(categoryId: _selectedCategoryId),
      (List<Product> list) {
        _products = list;
        notifyListeners();
      },
    );
    if (error != null) {
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
  }

  // ------------------------------------- ViewModels dos componentes do DS

  SearchBarViewModel searchBar({Rect? Function()? barRect}) =>
      SearchBarFactory.homeTrigger(onTap: () => openSearch(barRect: barRect?.call()));

  ActionButtonViewModel get filterButton => ActionButtonFactory.filter(onPressed: openCatalog);

  /// Sacola com o número de unidades (007 D-C): abre o painel lateral.
  ActionButtonViewModel get bagButton =>
      ActionButtonFactory.bag(count: _cart.count, onPressed: openCartPanel, onHero: true);

  ActionButtonViewModel get themeButton => ActionButtonFactory.heroIcon(
        icon: _theme.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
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
          onTap: openPromotions,
        );

  /// Banner → Promoções com a do banner no topo (022-A). Sem promoção ativa, sem banner.
  void openPromotions() {
    final p = _promotion;
    if (p != null) _coordinator.goToPromotions(p.id);
  }

  CategoryTabsViewModel get categoryTabs => CategoryTabsFactory.make(
        labels: ['Todos', ..._categories.map((c) => c.name)],
        selectedIndex: _selectedCategory,
        onSelected: selectCategory,
      );

  List<ProductCardViewModel> get productCards => [
        for (final p in _products)
          p.isAvailable
              ? ProductCardFactory.make(
                  title: p.name,
                  subtitle: p.subtitle,
                  priceLabel: Formatters.money(p.displayPrice),
                  rating: p.rating,
                  imageSource: p.imageUrl,
                  heroTag: 'product-${p.id}', // 013
                  onTap: () => openProduct(p),
                  onAdd: () => addToCart(p),
                )
              : ProductCardFactory.unavailable(
                  title: p.name,
                  subtitle: 'Indisponível',
                  priceLabel: Formatters.money(p.displayPrice),
                  rating: p.rating,
                  imageSource: p.imageUrl,
                  heroTag: 'product-${p.id}', // 013
                  onTap: () => openProduct(p),
                ),
      ];

  BottomNavBarViewModel get bottomNav => BottomNavBarFactory.coffeeShop(
        selected: _tab,
        bagCount: _cart.count,
        notificationCount: _notifications?.unread.value ?? 0,
        onSelected: selectTab,
      );

  /// `null` quando há produtos para mostrar.
  /// Erros de tela inteira e o loading ficam com o host das inter telas (spec 004).
  StateViewViewModel? get contentState {
    if (_status == HomeStatus.loading) return null;
    if (_status == HomeStatus.error) {
      return StateViewFactory.error(message: _errorMessage, onAnimatedRetry: _retryLoad);
    }
    if (_products.isNotEmpty) return null;
    return StateViewFactory.empty(
      title: InterScreenTexts.emptyCategory,
      actionLabel: 'Ver catálogo',
      onAction: openCatalog,
    );
  }

  Future<bool> _retryLoad() async {
    await load();
    return _status == HomeStatus.ready;
  }

  @override
  void dispose() {
    _cart.removeListener(notifyListeners);
    _favorites.removeListener(notifyListeners);
    _theme.removeListener(notifyListeners);
    _notifications?.unread.removeListener(notifyListeners);
    _notifications?.release();
    _menuRequests?.removeListener(_showMenu);
    super.dispose();
  }
}
