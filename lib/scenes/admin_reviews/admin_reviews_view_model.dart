import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_reviews_coordinator.dart';
import 'admin_reviews_server.dart';

/// Fila de análise humana (025 US4, cenário 1): na ordem do servidor (divergência → não recebido
/// → aguardando, o mais antigo primeiro). Volta do detalhe → recarrega.
class AdminReviewsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminReviewsViewModel({
    required AdminReviewsServer server,
    required AdminReviewsCoordinator coordinator,
    DateTime Function()? now,
  })  : _server = server,
        _coordinator = coordinator,
        _now = now ?? DateTime.now;

  final AdminReviewsServer _server;
  final AdminReviewsCoordinator _coordinator;
  final DateTime Function() _now;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  static const emptyText = 'Nenhum pedido esperando análise.';

  List<ReviewQueueItem> _items = const [];
  List<ReviewQueueItem> get items => _items;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminReviews, _server.queue, (List<ReviewQueueItem> list) {
      _items = list;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  Future<void> open(String orderId) async {
    await _coordinator.openReview(orderId);
    await load();
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Revisões', onBack: _coordinator.close);

  List<ReviewQueueTileViewModel> get tiles => [
        for (final i in _items)
          ReviewQueueTileFactory.make(
            reason: i.reason,
            orderLabel: 'Pedido ${AdminFormat.orderNumber(i.orderId)}',
            customer: i.customerName,
            total: Formatters.money(i.total),
            waiting: _now().difference(i.enteredAt),
            onTap: () => open(i.orderId),
          ),
      ];
}
