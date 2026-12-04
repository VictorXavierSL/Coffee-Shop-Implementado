import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'search_coordinator.dart';
import 'search_server.dart';

/// Áreas do loading compacto: a lista (topo) e a próxima página (fim).
const searchResultsArea = 'results';
const searchMoreArea = 'more';

/// Tela de busca (031 US2): espera 300 ms sem digitar, busca com 2 ou mais caracteres e descarta
/// respostas antigas (a mais nova vence). Campo vazio mostra o histórico e os mais pedidos.
class SearchViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  SearchViewModel({
    required SearchServer server,
    required SearchCoordinator coordinator,
    required CartStore cartStore,
    this.debounce = const Duration(milliseconds: 300),
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore {
    _cart.addListener(notifyListeners);
  }

  final SearchServer _server;
  final SearchCoordinator _coordinator;
  final CartStore _cart;
  final Duration debounce;

  String _query = '';
  Timer? _timer;
  List<String> _history = const [];
  List<Product> _popular = const [];
  List<Product> _results = const [];
  int _total = 0;
  int? _nextOffset;
  bool _searched = false;

  /// Muda quando a cena troca o texto da barra (toque no histórico): a barra é recriada.
  int fieldVersion = 0;

  String get query => _query;
  bool get isSearching => SearchText.isSearchable(_query);
  bool get isLoading => isCompactLoading(searchResultsArea);
  bool get isLoadingMore => isCompactLoading(searchMoreArea);
  List<Product> get results => _results;
  List<String> get history => _history;
  List<Product> get popular => _popular;
  int get total => _total;

  /// Histórico e mais pedidos (falha silenciosa: a busca continua funcionando).
  Future<void> start() async {
    try {
      _history = await _server.history();
    } catch (_) {}
    notifyListeners();
    try {
      _popular = await _server.popular();
    } catch (_) {}
    notifyListeners();
  }

  void onChanged(String value) {
    _query = value;
    _timer?.cancel();
    if (!isSearching) {
      _results = const [];
      _searched = false;
      _nextOffset = null;
      notifyListeners();
      return;
    }
    _timer = Timer(debounce, _search);
  }

  /// "Enter" no teclado: busca sem esperar.
  void onSubmitted(String value) {
    _query = value;
    _timer?.cancel();
    if (isSearching) _search();
  }

  void selectHistory(String term) {
    fieldVersion++;
    onSubmitted(term);
  }

  Future<void> clearHistory() async {
    await _server.clearHistory();
    _history = const [];
    notifyListeners();
  }

  Future<void> _search() async {
    final term = SearchText.clean(_query);
    final error = await runCompact(searchResultsArea, () => _server.search(term), (ProductPage page) {
      _results = page.items;
      _total = page.total;
      _nextOffset = page.nextOffset;
      _searched = true;
      notifyListeners();
    });
    if (error != null) {
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
      return;
    }
    if (_searched) {
      try {
        await _server.remember(term);
        _history = await _server.history();
        notifyListeners();
      } catch (_) {}
    }
  }

  /// Fim da lista: próxima página, só se houver e nenhuma estiver carregando.
  Future<void> loadMore() async {
    final offset = _nextOffset;
    if (offset == null || isLoadingMore || isLoading) return;
    final term = SearchText.clean(_query);
    final error = await runCompact(searchMoreArea, () => _server.search(term, offset: offset), (ProductPage page) {
      _results = [..._results, ...page.items];
      _nextOffset = page.nextOffset;
      notifyListeners();
    });
    if (error != null) {
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
    if (action == InterScreenAction.goMenu || action == InterScreenAction.goHome) _coordinator.back();
  }

  void openProduct(Product product) => _coordinator.goToProductDetail(product.id);

  /// "+": grava no carrinho da conta (007); erro → mensagem curta (research R11).
  Future<void> addToCart(Product product) async {
    if (!product.isAvailable) return;
    final error = await _cart.add(product);
    _coordinator.showMessage(error == null
        ? AppMessageFactory.success('${product.name} (M) adicionado à sacola.')
        : AppMessageFactory.error(error));
  }

  void openCartPanel() => _coordinator.openCartPanel();

  /// Sacola com o número de unidades, ao lado da barra de busca (007 D-C).
  ActionButtonViewModel get bagButton => ActionButtonFactory.bag(count: _cart.count, onPressed: openCartPanel);

  // ------------------------------------- ViewModels dos componentes do DS

  /// O foco vem da View no fim da transição (marco `keyboard`).
  SearchBarViewModel get searchBar => SearchBarFactory.active(
        initialValue: _query,
        autofocus: false,
        onBack: _coordinator.back,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      );

  SearchHistoryListViewModel get historyList =>
      SearchHistoryListFactory.recent(entries: _history, onSelected: selectHistory, onClear: clearHistory);

  List<ProductListTileViewModel> get resultTiles => [for (final p in _results) _tile(p)];
  List<ProductListTileViewModel> get popularTiles => [for (final p in _popular) _tile(p)];

  ProductListTileViewModel _tile(Product p) => p.isAvailable
      ? ProductListTileFactory.make(
          title: p.name,
          subtitle: p.subtitle,
          priceLabel: 'a partir de ${Formatters.money(p.fromPrice)}',
          rating: p.reviewCount > 0 ? p.rating : null,
          imageSource: p.imageUrl,
          onTap: () => openProduct(p),
          onAdd: () => addToCart(p),
        )
      : ProductListTileFactory.unavailable(
          title: p.name,
          subtitle: p.subtitle,
          rating: p.reviewCount > 0 ? p.rating : null,
          imageSource: p.imageUrl,
          onTap: () => openProduct(p),
        );

  /// "Nenhum café encontrado" com "Ver catálogo" (031 FR-007).
  StateViewViewModel? get emptyState => isSearching && _searched && !isLoading && _results.isEmpty
      ? StateViewFactory.empty(
          title: InterScreenTexts.noResults,
          message: InterScreenTexts.noResultsMessage,
          actionLabel: 'Ver catálogo',
          onAction: _coordinator.goToCatalog,
        )
      : null;

  @override
  void dispose() {
    _timer?.cancel();
    _cart.removeListener(notifyListeners);
    super.dispose();
  }
}
