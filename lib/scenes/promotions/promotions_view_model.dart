import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'promotions_coordinator.dart';
import 'promotions_server.dart';

enum PromotionsStatus { loading, ready, error }

/// Promoções (022-A US2): a do banner em destaque no topo, cada uma com o cupom, "Salvar cupom"
/// e "Ver cafés"; sem promoção, o café fumegante parado.
class PromotionsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  PromotionsViewModel({
    required PromotionsServer server,
    required PromotionsCoordinator coordinator,
    this.highlightId,
    CartStore? cartStore,
  })  : _server = server,
        _coordinator = coordinator,
        _cart = cartStore {
    _cart?.addListener(notifyListeners);
  }

  final PromotionsServer _server;
  final PromotionsCoordinator _coordinator;
  final CartStore? _cart;

  /// A promoção do banner da Home (vai para o topo, em destaque).
  final String? highlightId;

  PromotionsStatus _status = PromotionsStatus.loading;
  String _errorMessage = '';
  List<Promotion> _items = const [];
  final _saving = <String>{};

  PromotionsStatus get status => _status;

  /// Destaque primeiro; o resto na ordem do servidor.
  List<Promotion> get promotions => [
        ..._items.where((p) => p.id == highlightId),
        ..._items.where((p) => p.id != highlightId),
      ];

  Future<void> load() async {
    _status = PromotionsStatus.loading;
    notifyListeners();
    final error = await runBlocking(InterScreenTexts.promotionsLoad, _server.promotions, (List<Promotion> list) {
      _items = list;
      _status = PromotionsStatus.ready;
      notifyListeners();
    });
    if (error != null) {
      _errorMessage = ErrorCatalog.resolve(error).title;
      _status = PromotionsStatus.error;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    if (action == InterScreenAction.goLogin) _coordinator.sessionExpired();
    if (action == InterScreenAction.goMenu || action == InterScreenAction.goHome) _coordinator.back();
  }

  /// "Salvar cupom" → "Salvo" (idempotente no servidor).
  Future<void> save(Promotion p) async {
    final code = p.couponCode;
    if (code == null || p.isSaved || _saving.contains(p.id)) return;
    _saving.add(p.id);
    notifyListeners();
    try {
      await _server.save(code);
      _items = [for (final i in _items) i.id == p.id ? i.copyWith(isSaved: true) : i];
      _coordinator.showMessage(AppMessageFactory.success('Cupom $code salvo. Use no pagamento.'));
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _coordinator.showMessage(AppMessageFactory.error(e.message));
    } catch (_) {
      _coordinator.showMessage(AppMessageFactory.error(InterScreenTexts.couponSaveFailed));
    } finally {
      _saving.remove(p.id);
      notifyListeners();
    }
  }

  void seeProducts(Promotion p) => _coordinator.goToPromotionProducts(p);

  void back() => _coordinator.back();

  void openCartPanel() => _coordinator.openCartPanel();

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Promoções', onBack: back)
      .withBag(ActionButtonFactory.bag(count: _cart?.count ?? 0, onPressed: openCartPanel));

  List<PromotionCardViewModel> get cards => [
        for (final p in promotions)
          PromotionCardFactory.make(
            tag: p.tag,
            title: p.title,
            rule: p.rule,
            endsAt: p.endsAt,
            couponCode: p.couponCode ?? '',
            isSaved: p.isSaved,
            isSaving: _saving.contains(p.id),
            hasProducts: p.hasProducts,
            isHighlighted: p.id == highlightId,
            imageSource: p.imageUrl,
            onSave: () => save(p),
            onSeeProducts: () => seeProducts(p),
          ),
      ];

  StateViewViewModel? get contentState {
    if (_status == PromotionsStatus.loading) return null;
    if (_status == PromotionsStatus.error) return StateViewFactory.error(message: _errorMessage, onRetry: load);
    if (_items.isNotEmpty) return null;
    return StateViewFactory.empty(
      title: 'Nenhuma promoção agora. Volte em breve!',
      actionLabel: 'Ver cardápio',
      onAction: back,
      animationId: StateAnimationId.coffeeSteaming,
    );
  }

  @override
  void dispose() {
    _cart?.removeListener(notifyListeners);
    super.dispose();
  }
}
