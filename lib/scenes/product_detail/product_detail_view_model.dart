import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/safe_change_notifier.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'product_detail_coordinator.dart';
import 'product_detail_server.dart';

/// Área do loading compacto das avaliações (006 R8).
const reviewsArea = 'reviews';

class ProductDetailViewModel extends ChangeNotifier
    with SafeChangeNotifier, InterScreenController {
  ProductDetailViewModel({
    required this.productId,
    required ProductDetailServer server,
    required ProductDetailCoordinator coordinator,
    required CartStore cartStore,
    required FavoritesStore favoritesStore,
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore,
        _favorites = favoritesStore {
    _favorites.addListener(notifyListeners);
  }

  final String productId;
  final ProductDetailServer _server;
  final ProductDetailCoordinator _coordinator;
  final CartStore _cart;
  final FavoritesStore _favorites;

  Product? _product;
  String? _errorMessage;
  bool _isLoading = true;
  String _selectedSize = 'M';
  bool _isDescriptionExpanded = false;
  final List<Review> _reviews = [];
  double _reviewAverage = 0;
  int _reviewTotal = 0;
  int? _nextReviews;
  bool _reviewsLoaded = false;
  bool _reviewsFailed = false;

  Product? get product => _product;
  bool get isLoading => _isLoading;
  String get selectedSize => _selectedSize;
  bool get isDescriptionExpanded => _isDescriptionExpanded;
  bool get isFavorite => _favorites.contains(productId);
  bool get isReviewsLoading => isCompactLoading(reviewsArea);
  bool get reviewsFailed => _reviewsFailed;
  bool get canLoadMoreReviews => _nextReviews != null && !isReviewsLoading;

  double get price => _product?.priceFor(_selectedSize) ?? 0;
  String get priceLabel => Formatters.money(price);

  // ------------------------------------------------------------- ações

  /// "Moendo os grãos…" em tela inteira; café inexistente ou indisponível → copo vazio com
  /// "Voltar ao cardápio" (spec 004 FR-005).
  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.productDetail,
        () => _server.product(productId), _apply);
    _isLoading = false;
    if (error != null) _errorMessage = ErrorCatalog.resolve(error).title;
    notifyListeners();
    if (_product != null) loadReviews();
  }

  /// Avaliações à parte (006 R8): loading compacto na seção; se falharem, o resto da tela fica.
  /// [more] pede as próximas 5 ("Ver mais").
  Future<void> loadReviews({bool more = false}) async {
    if (more && _nextReviews == null) return;
    final offset = more ? _nextReviews! : 0;
    _reviewsFailed = false;
    notifyListeners();
    final error = await runCompact(reviewsArea, () => _server.reviews(productId, offset: offset), (ReviewPage page) {
      if (!more) _reviews.clear();
      _reviews.addAll(page.items);
      _reviewAverage = page.average;
      _reviewTotal = page.total;
      _nextReviews = page.nextOffset;
      _reviewsLoaded = true;
      notifyListeners();
    });
    if (error != null) {
      _reviewsFailed = true;
      notifyListeners();
    }
  }

  void _apply(Product product) {
    _product = product;
    final sizes = product.sizes.map((s) => s.code);
    if (!sizes.contains(_selectedSize)) _selectedSize = sizes.first;
    notifyListeners();
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goMenu || InterScreenAction.goHome:
        _coordinator.back();
      case _:
        break;
    }
  }

  void selectSize(String code) {
    _selectedSize = code;
    notifyListeners();
  }

  void toggleDescription() {
    _isDescriptionExpanded = !_isDescriptionExpanded;
    notifyListeners();
  }

  /// Atualização otimista (006 R5): o coração muda na hora e volta se o servidor recusar.
  Future<void> toggleFavorite() async {
    final adding = !isFavorite;
    final ok = await _favorites.toggle(productId);
    _coordinator.showMessage(ok
        ? AppMessageFactory.info(adding ? 'Salvo nos favoritos.' : 'Removido dos favoritos.')
        : AppMessageFactory.error(InterScreenTexts.favoriteFailed));
  }

  void buyNow() {
    final p = _product;
    if (p == null || !p.isAvailable) return;
    _cart.add(p, sizeCode: _selectedSize);
    _coordinator.goToOrder();
  }

  void back() => _coordinator.back();

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.detail(
        title: 'Detalhes',
        isFavorite: isFavorite,
        onBack: back,
        onFavorite: toggleFavorite,
      );

  /// Só o erro que não é de tela inteira (o resto fica com o host das inter telas).
  StateViewViewModel? get contentState {
    if (_errorMessage != null) {
      return StateViewFactory.error(message: _errorMessage!, onRetry: load);
    }
    return null;
  }

  List<FeatureBadgeViewModel> get features => [
        for (final code in _product?.features ?? const <String>[])
          if (FeatureBadgeFactory.fromCode(code) case final badge?) badge,
      ];

  List<SelectableChipViewModel> get sizeOptions => [
        for (final size in _product?.sizes ?? const <ProductSize>[])
          SelectableChipFactory.size(
            label: size.code,
            caption: size.ml == null ? null : '${size.ml} ml',
            isSelected: size.code == _selectedSize,
            onSelected: () => selectSize(size.code),
          ),
      ];

  /// Cartão "GRÃO"; café sem grão não mostra o cartão.
  BeanCardViewModel? get beanCard {
    final bean = _product?.bean;
    if (bean == null) return null;
    return BeanCardFactory.make(
      name: bean.name,
      origin: bean.origin,
      roast: switch (bean.roast) {
        BeanRoast.light => 'torra clara',
        BeanRoast.medium => 'torra média',
        BeanRoast.dark => 'torra escura',
      },
      artKey: bean.illustration,
    );
  }

  /// Os 4 índices; o ausente (`null`) não vira linha (0 aparece com 5 grãos claros).
  List<BeanScaleViewModel> get sensoryScales {
    final p = _product?.profile;
    if (p == null) return const [];
    return [
      for (final (label, value) in [
        ('Amargor', p.bitterness),
        ('Doçura', p.sweetness),
        ('Acidez', p.acidity),
        ('Corpo', p.body),
      ])
        if (value != null) BeanScaleFactory.index(label: label, value: value),
    ];
  }

  /// `null` até a primeira página chegar.
  RatingSummaryViewModel? get ratingSummary => !_reviewsLoaded
      ? null
      : RatingSummaryFactory.make(average: _reviewAverage, count: _reviewTotal);

  List<ReviewTileViewModel> get reviewTiles => [
        for (final r in _reviews)
          ReviewTileFactory.make(
            authorName: r.authorName,
            rating: r.rating,
            dateLabel: Formatters.date(r.createdAt.toLocal()),
            comment: r.comment,
          ),
      ];

  ActionButtonViewModel get moreReviewsButton => ActionButtonFactory.outline(
        label: 'Ver mais',
        onPressed: canLoadMoreReviews ? () => loadReviews(more: true) : null,
      );

  ActionButtonViewModel get retryReviewsButton => ActionButtonFactory.outline(
        label: InterScreenTexts.retry,
        onPressed: () => loadReviews(more: _reviewsLoaded),
      );

  ActionButtonViewModel get buyButton {
    final available = _product?.isAvailable ?? false;
    return ActionButtonFactory.primary(
      label: available ? 'Comprar agora' : 'Indisponível',
      isEnabled: available,
      onPressed: buyNow,
    );
  }

  @override
  void dispose() {
    _favorites.removeListener(notifyListeners);
    super.dispose();
  }
}
