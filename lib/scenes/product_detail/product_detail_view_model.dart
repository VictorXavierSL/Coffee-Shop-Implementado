import 'dart:async';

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
    this.editing,
    ProductReviewServer? reviewServer,
  })  : _server = server,
        _reviewServer = reviewServer,
        _coordinator = coordinator,
        _cart = cartStore,
        _favorites = favoritesStore {
    _favorites.addListener(notifyListeners);
    _cart.addListener(notifyListeners);
  }

  final String productId;

  /// Linha do carrinho em edição (023, "Editar"): o botão vira "Salvar alterações".
  final CartLine? editing;
  bool get isEditing => editing != null;
  final ProductDetailServer _server;
  final ProductReviewServer? _reviewServer;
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

  // Personalização (023): escolhas locais até "Adicionar"; o preço que vale é o do servidor.
  String? _sugar;
  String? _milk;
  final Map<String, int> _extras = {};
  String _note = '';

  Product? get product => _product;
  bool get isLoading => _isLoading;
  String get selectedSize => _selectedSize;
  bool get isDescriptionExpanded => _isDescriptionExpanded;
  bool get isFavorite => _favorites.contains(productId);
  bool get isReviewsLoading => isCompactLoading(reviewsArea);
  bool get reviewsFailed => _reviewsFailed;
  bool get canLoadMoreReviews => _nextReviews != null && !isReviewsLoading;

  CustomizationOptions? get options => _product?.customization;

  /// Escolhas atuais, no formato do contrato.
  Customization get customization => Customization(
        sugar: _sugar,
        milk: _milk,
        extras: {for (final e in _extras.entries) if (e.value > 0) e.key: e.value},
        note: _note.trim().isEmpty ? null : _note,
      );

  /// Prévia: tamanho + leite + adicionais, com os preços que o servidor mandou (research R4).
  double get price {
    final base = _product?.priceFor(_selectedSize) ?? 0;
    final extra = options?.extrasPrice(customization) ?? 0;
    return ((base * 100).round() + (extra * 100).round()) / 100;
  }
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
    final line = editing;
    if (line != null) _selectedSize = line.size;
    final sizes = product.sizes.map((s) => s.code);
    if (!sizes.contains(_selectedSize)) _selectedSize = sizes.first;
    final o = product.customization;
    final start = line?.customization ?? o?.defaults ?? const Customization();
    _sugar = start.sugar ?? o?.sugar.defaultId;
    _milk = o?.milk == null ? null : (start.milk ?? o!.milk!.defaultId);
    _extras
      ..clear()
      ..addAll(start.extras);
    _note = start.note ?? '';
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

  void selectSugar(String id) {
    _sugar = id;
    notifyListeners();
  }

  void selectMilk(String id) {
    _milk = id;
    notifyListeners();
  }

  /// "+" e "−" de um adicional, sempre entre 0 e o limite.
  void changeExtra(String id, int delta) {
    final extra = options?.extra(id);
    if (extra == null) return;
    final next = (_extras[id] ?? 0) + delta;
    if (next < 0 || next > extra.maxQuantity) return;
    _extras[id] = next;
    notifyListeners();
  }

  /// Observação (o campo já corta no limite; o servidor limpa de novo).
  void changeNote(String value) {
    _note = value;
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

  bool _adding = false;

  /// "Comprar": grava no carrinho da conta (007) com a personalização (023) e abre o pedido; erro →
  /// mensagem curta. No modo edição, "Salvar alterações" troca a linha e volta ao carrinho.
  Future<void> buyNow() async {
    final p = _product;
    if (p == null || !p.isAvailable || _adding) return;
    final line = editing;
    if (line != null) return _save(line);
    _adding = true;
    final error = await _cart.add(p, sizeCode: _selectedSize, customization: p.customization == null ? null : customization);
    _adding = false;
    if (error != null) {
      _coordinator.showMessage(AppMessageFactory.error(error));
      return;
    }
    _coordinator.goToOrder();
  }

  Future<void> _save(CartLine line) async {
    _adding = true;
    final error = await _cart.edit(line.lineId, sizeCode: _selectedSize, quantity: line.quantity, customization: customization);
    _adding = false;
    if (error != null) {
      _coordinator.showMessage(AppMessageFactory.error(error));
      return;
    }
    _coordinator.back();
  }

  void openCartPanel() => _coordinator.openCartPanel();

  void back() => _coordinator.back();

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.detail(
        title: 'Detalhes',
        isFavorite: isFavorite,
        onBack: back,
        onFavorite: toggleFavorite,
      ).withBag(ActionButtonFactory.bag(count: _cart.count, onPressed: openCartPanel));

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
            verifiedPurchase: r.verifiedPurchase,
            featured: r.featured,
          ),
      ];

  // ------------------------------------------------------------- 019: avaliar este café

  static const onlyBuyers = 'Só quem comprou pode avaliar.';
  static const reviewThanks = 'Obrigado pela avaliação!';

  bool _rating = false;
  int _draftRating = 0;
  String _draftComment = '';
  String? _ratingError;
  bool _savingReview = false;

  MyReview? get myReview => _product?.myReview;

  /// Link "Avaliar este café": comprou, recebeu e ainda não avaliou (FR-009).
  bool get canRateHere => _reviewServer != null && (_product?.canReview ?? false) && myReview == null;

  /// "Só quem comprou pode avaliar." para quem nunca recebeu o café.
  bool get showOnlyBuyers => _product != null && !(_product!.canReview) && myReview == null;

  /// A avaliação do cliente, oculta pela moderação (026): só ele vê, com o aviso.
  ReviewTileViewModel? get myHiddenReview {
    final r = myReview;
    if (r == null || !r.hidden) return null;
    return ReviewTileFactory.make(
      authorName: 'Sua avaliação',
      rating: r.rating,
      dateLabel: Formatters.date(r.updatedAt.toLocal()),
      comment: r.comment,
      hidden: true,
    );
  }

  bool get isRatingOpen => _rating;

  void openRating() {
    _rating = true;
    _draftRating = 0;
    _draftComment = '';
    _ratingError = null;
    notifyListeners();
  }

  void closeRating() {
    _rating = false;
    notifyListeners();
  }

  RatingFormViewModel get ratingForm => RatingFormFactory.make(
        title: 'Avaliar ${_product?.name ?? 'este café'}',
        rating: _draftRating,
        comment: _draftComment,
        commentCount: ReviewText.count(_draftComment),
        maxLength: ReviewText.max,
        errorText: _ratingError,
        isSaving: _savingReview,
        onRatingChanged: (v) {
          _draftRating = v;
          _ratingError = null;
          notifyListeners();
        },
        onCommentChanged: (v) {
          _draftComment = ReviewText.clip(v);
          notifyListeners();
        },
        onSubmit: submitRating,
      );

  /// Envia; uma falha mantém a nota e o texto (FR-011). Depois, relê o café e as avaliações.
  Future<void> submitRating() async {
    final server = _reviewServer;
    if (server == null || _savingReview) return;
    if (_draftRating < 1) {
      _ratingError = 'Escolha de 1 a 5 estrelas.';
      notifyListeners();
      return;
    }
    _savingReview = true;
    _ratingError = null;
    notifyListeners();
    try {
      await server.save(productId, _draftRating, ReviewText.clean(_draftComment));
      _rating = false;
      _coordinator.showMessage(AppMessageFactory.success(reviewThanks));
      final fresh = await _server.product(productId);
      _product = fresh;
      unawaited(loadReviews());
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _ratingError = e.code == 'review_not_allowed' ? onlyBuyers : ErrorCatalog.resolve(e).title;
    } finally {
      _savingReview = false;
      notifyListeners();
    }
  }

  /// Açúcar: escolha única, sem custo.
  List<SelectableChipViewModel> get sugarOptions => [
        for (final o in options?.sugar.options ?? const <OptionItem>[])
          SelectableChipFactory.category(label: o.label, isSelected: o.id == _sugar, onSelected: () => selectSugar(o.id)),
      ];

  /// Leite: some no café sem leite; vegetal com a legenda "+ R$ 2,00".
  List<SelectableChipViewModel> get milkOptions => [
        for (final o in options?.milk?.options ?? const <OptionItem>[])
          SelectableChipFactory.size(
            label: o.label,
            caption: o.price > 0 ? '+ ${Formatters.money(o.price)}' : null,
            isSelected: o.id == _milk,
            onSelected: () => selectMilk(o.id),
          ),
      ];

  List<ExtraStepperRowViewModel> get extraRows => [
        for (final e in options?.extras ?? const <ExtraOption>[])
          ExtraStepperRowFactory.make(
            name: e.name,
            priceLabel: '+ ${Formatters.money(e.price)}',
            quantity: _extras[e.id] ?? 0,
            max: e.maxQuantity,
            isAvailable: e.isAvailable,
            onIncrement: () => changeExtra(e.id, 1),
            onDecrement: () => changeExtra(e.id, -1),
          ),
      ];

  /// Observação de até 100 caracteres, com o contador "N/100".
  AppTextFieldViewModel get noteField => AppTextFieldFactory.text(
        label: 'Observação',
        hint: 'Ex.: bem quente',
        initialValue: _note,
        maxLength: options?.noteMaxLength ?? 100,
        onChanged: changeNote,
      );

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
      label: !available ? 'Indisponível' : (isEditing ? 'Salvar alterações' : 'Comprar agora'),
      isEnabled: available,
      onPressed: buyNow,
    );
  }

  @override
  void dispose() {
    _favorites.removeListener(notifyListeners);
    _cart.removeListener(notifyListeners);
    super.dispose();
  }
}
