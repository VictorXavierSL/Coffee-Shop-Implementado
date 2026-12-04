import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'dart:async';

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

  // 008: mapa da entrega.
  DeliveryMap? _map;
  bool _tilesFailed = false;
  Timer? _poll;

  /// Intervalo da consulta com a tela aberta (008 FR-004).
  static const pollInterval = Duration(seconds: 5);

  /// Sem nenhuma imagem do mapa real nesse tempo, o app passa ao mapa simplificado (FR-011).
  static const tilesTimeout = Duration(seconds: 5);

  /// Loja (Praça dos Girassóis) enquanto o mapa não chega.
  static const storePoint = MapPoint(-10.1845, -48.3336);

  DeliveryMap? get deliveryMap => _map;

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
    if (error == null) await loadMap();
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

  /// Consulta o mapa sem loading (falha → fica o último, ou o mapa simplificado).
  Future<void> loadMap() async {
    try {
      _map = await _server.map(orderId);
    } on Object {
      // Mapa é complemento: nunca vira inter tela (FR-011).
    }
    notifyListeners();
  }

  /// Com a tela aberta: pedido e mapa a cada 5 s, em silêncio.
  void startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(pollInterval, (_) => _tick());
  }

  Future<void> _tick() async {
    try {
      _order = await _server.order(orderId);
    } on Object {
      return;
    }
    await loadMap();
  }

  /// A View avisa: 5 s sem nenhuma imagem do mapa real.
  void onTilesTimeout() {
    if (_tilesFailed) return;
    _tilesFailed = true;
    notifyListeners();
  }

  /// "Tentar de novo" no mapa simplificado.
  Future<void> retryRealMap() async {
    _tilesFailed = false;
    await loadMap();
  }

  /// Mapa simplificado: o servidor mandou o plano B, ou as imagens não vieram.
  bool get useSimpleMap => _map == null || _map!.isFallback || _tilesFailed;

  /// Pontos do trajeto (vazio na retirada).
  List<MapPoint> get routePoints => _map?.route?.points ?? const [];

  SimpleMapViewModel get simpleMap {
    final m = _map;
    GeoXY xy(MapPoint p) => (lat: p.lat, lng: p.lng);
    final store = xy(m?.store ?? storePoint);
    final retry = m == null || _tilesFailed ? retryRealMap : null;
    if (m == null || m.destination == null) {
      return SimpleMapFactory.pickUp(store: store, showNotice: m != null && m.deliveryType == DeliveryType.deliver, onRetry: retry);
    }
    return SimpleMapFactory.delivery(
      store: store,
      destination: xy(m.destination!),
      route: [for (final p in routePoints) xy(p)],
      courier: m.courierPosition == null ? null : xy(m.courierPosition!),
      onRetry: retry,
    );
  }

  MapSummaryViewModel? get mapSummary {
    final m = _map;
    if (m == null) return null;
    return MapSummaryFactory.make(
      stage: m.stageLabel,
      distanceMeters: m.deliveryType == DeliveryType.deliver ? m.route?.distanceMeters : null,
      etaMinutes: m.etaMinutes,
      courierName: m.courierName,
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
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
    if (error == null) await loadMap();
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

  bool get isDelivered => _order?.status.isClosed ?? false;

  String get headline {
    final o = _order;
    if (o == null) return '';
    if (o.status.isClosed) {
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
        OrderStatus.awaitingCourier => ('Aguardando entregador', 'Seu café está pronto e o entregador já vem buscar.'),
        OrderStatus.readyForPickup => ('Pronto para retirada', 'Retire seu pedido no balcão.'),
        OrderStatus.atDoor => ('Estamos na porta', 'Seu café chegou!'),
        OrderStatus.completed || OrderStatus.pickedUp => ('Pedido concluído', 'Bom café! Obrigado pela preferência.'),
        OrderStatus.cancelled => ('Pedido cancelado', 'Veja o detalhamento do pedido.'),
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
