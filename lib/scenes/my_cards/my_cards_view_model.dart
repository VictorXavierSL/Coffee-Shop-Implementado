import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'my_cards_coordinator.dart';
import 'my_cards_server.dart';

/// "Meus cartões" (011-B, US3): lista, adicionar pela tela da 011-A e remover com confirmação.
class MyCardsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  MyCardsViewModel({required MyCardsServer server, required MyCardsCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final MyCardsServer _server;
  final MyCardsCoordinator _coordinator;

  static const empty = 'Nenhum cartão salvo';
  static const footer = 'Até 5 cartões. No pagamento, o CVV é pedido de novo a cada compra.';
  static const removed = 'Cartão removido.';

  List<SavedCard> _cards = const [];
  bool _loaded = false;
  String? _loadError;
  String? _removing;

  List<SavedCard> get cards => _cards;
  bool get canAdd => _cards.length < 5;

  Future<void> load() async {
    _loadError = null;
    final error = await runBlocking(InterScreenTexts.myCards, _server.list, (List<SavedCard> list) {
      _cards = list;
      _loaded = true;
      notifyListeners();
    });
    if (error != null && !_loaded) {
      _loadError = ErrorCatalog.resolve(error).title;
      notifyListeners();
    }
  }

  Future<void> add() async {
    final card = await _coordinator.addCard();
    if (card != null) await load();
  }

  /// Confirma; falha mantém o cartão na lista.
  Future<void> remove(SavedCard card) async {
    if (_removing != null || !await _coordinator.confirmRemove(card.label)) return;
    _removing = card.id;
    notifyListeners();
    try {
      await _server.remove(card.id);
      _cards = [for (final c in _cards) if (c.id != card.id) c];
      _coordinator.showMessage(AppMessageFactory.success(removed));
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _coordinator.sessionExpired();
      } else if (e.code == 'card_not_found') {
        _cards = [for (final c in _cards) if (c.id != card.id) c]; // já tinha saído
      } else {
        _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
      }
    } finally {
      _removing = null;
      notifyListeners();
    }
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.close();
      case _:
        break;
    }
  }

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Meus cartões', onBack: _coordinator.close);

  List<SavedCardTileViewModel> get tiles => [
        for (final c in _cards)
          SavedCardTileFactory.make(
            brandLabel: c.brand.label,
            last4: c.last4,
            holderName: c.holderName,
            expiry: c.expiry,
            isRemoving: _removing == c.id,
            onRemove: () => remove(c),
          ),
      ];

  ActionButtonViewModel get addButton =>
      ActionButtonFactory.secondary(label: '＋ Adicionar cartão', isEnabled: canAdd, onPressed: add);

  StateViewViewModel? get contentState {
    if (_loadError != null) return StateViewFactory.error(message: _loadError!, onRetry: load);
    if (_loaded && _cards.isEmpty) {
      return StateViewFactory.empty(title: empty, actionLabel: 'Adicionar cartão', onAction: add);
    }
    return null;
  }
}
