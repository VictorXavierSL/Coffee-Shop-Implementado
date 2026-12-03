import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/safe_change_notifier.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import 'order_tracking_coordinator.dart';
import 'order_tracking_server.dart';

/// Área do loading compacto do status (atualizar, spec 004).
const trackingStatusArea = 'status';

/// Figma: "High-Fidelity (Delivery)".
class OrderTrackingViewModel extends ChangeNotifier
    with SafeChangeNotifier, InterScreenController {
  OrderTrackingViewModel({
    required this.orderId,
    required OrderTrackingServer server,
    required OrderTrackingCoordinator coordinator,
  })  : _server = server,
        _coordinator = coordinator;

  final String orderId;
  final OrderTrackingServer _server;
  final OrderTrackingCoordinator _coordinator;

  Order? _order;
  String? _errorMessage;

  Order? get order => _order;
  bool get isRefreshing => isCompactLoading(trackingStatusArea);

  /// Primeira carga: "Localizando seu pedido…" em tela inteira; depois, compacto no status.
  /// Pedido inexistente → copo vazio com "Ir para o início" (spec 004 FR-005).
  Future<void> load() async {
    _errorMessage = null;
    final ApiException? error;
    if (_order == null) {
      notifyListeners();
      error = await runBlocking(
          InterScreenTexts.tracking, () => _server.order(orderId), _apply);
    } else {
      error = await runCompact(
          trackingStatusArea, () => _server.order(orderId), _apply);
    }
    if (error != null) {
      final text = ErrorCatalog.resolve(error).title;
      if (_order == null) {
        _errorMessage = text;
      } else {
        _coordinator.showMessage(AppMessageFactory.error(text));
      }
    }
    notifyListeners();
  }

  void _apply(Order order) {
    _order = order;
    notifyListeners();
  }

  @override
  void onInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        _coordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        _coordinator.goToHome();
      case _:
        break;
    }
  }

  /// "Atualizar status": na demonstração, avança uma etapa pelo
  /// `POST /demo/orders/{id}/advance` (a consulta `GET` nunca muda o pedido).
  Future<void> refresh() async {
    if (isRefreshing || _order == null) return load();
    final error = await runCompact(
        trackingStatusArea, () => _server.advanceDemo(orderId), _apply);
    if (error != null) {
      _coordinator.showMessage(
          AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
  }

  void goToHome() => _coordinator.goToHome();

  void callCourier() {
    final courier = _order?.courier;
    if (courier == null) return;
    _coordinator.showMessage(AppMessageFactory.info(
        'Ligando para ${courier.name} (${courier.phone})...'));
  }

  // ---------------------------------------------------- textos derivados

  bool get isDelivered => _order?.status == OrderStatus.delivered;

  String get headline {
    final o = _order;
    if (o == null) return '';
    if (o.status == OrderStatus.delivered) {
      return o.deliveryType == DeliveryType.deliver
          ? 'Pedido entregue!'
          : 'Pronto para retirar!';
    }
    return '${o.estimatedMinutes} minutos restantes';
  }

  String get destination {
    final o = _order;
    if (o == null) return '';
    return o.deliveryType == DeliveryType.deliver
        ? 'Entrega em ${o.address?.title ?? 'seu endereço'}'
        : 'Retirada na loja · Pedido ${o.id}';
  }

  (String, String) get _statusTexts =>
      switch (_order?.status ?? OrderStatus.placed) {
        OrderStatus.placed => (
            'Pedido recebido',
            'A loja confirmou o seu pedido.'
          ),
        OrderStatus.preparing => (
            'Preparando seu café',
            'Nosso barista está preparando seu pedido.'
          ),
        OrderStatus.onTheWay => (
            'Saiu para entrega',
            'Vamos entregar no menor tempo possível.'
          ),
        OrderStatus.delivered => (
            'Pedido concluído',
            'Bom café! Obrigado pela preferência.'
          ),
        // 1.3.0 (007): o acompanhamento só abre depois de aprovado; estes ficam por segurança.
        OrderStatus.awaitingPayment => (
            'Aguardando o pagamento',
            'Assim que o banco confirmar, a loja começa o preparo.'
          ),
        OrderStatus.notPaid => (
            'Pedido não pago',
            'Nada foi cobrado. Seu carrinho continua salvo.'
          ),
      };

  // ------------------------------------- ViewModels dos componentes do DS

  TopBarViewModel get topBar => TopBarViewModel(
        title: 'Acompanhar pedido',
        leading: ActionButtonFactory.back(onPressed: goToHome),
      );

  /// Só o erro que não é de tela inteira (o resto fica com o host das inter telas).
  StateViewViewModel? get contentState {
    if (_errorMessage != null) {
      return StateViewFactory.error(message: _errorMessage!, onRetry: load);
    }
    return null;
  }

  StepProgressViewModel get progress => StepProgressFactory.orderStatus(
      completedSteps: _order?.status.completedSteps ?? 0);

  StatusCardViewModel get statusCard {
    final (title, message) = _statusTexts;
    return StatusCardFactory.orderStatus(title: title, message: message);
  }

  StatusCardViewModel? get courierCard {
    final courier = _order?.courier;
    if (courier == null) return null;
    return StatusCardFactory.courier(
      name: courier.name,
      role: 'Entregador parceiro',
      onCall: callCourier,
    );
  }

  ActionButtonViewModel get mainButton => isDelivered
      ? ActionButtonFactory.primary(
          label: 'Voltar ao início', onPressed: goToHome)
      : ActionButtonFactory.secondary(
          label: isRefreshing ? 'Atualizando...' : 'Atualizar status',
          isEnabled: !isRefreshing,
          onPressed: refresh,
        );
}
