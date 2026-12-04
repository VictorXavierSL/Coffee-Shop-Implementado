import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import '../../app/file_saver.dart';
import 'order_detail_coordinator.dart';
import 'order_detail_server.dart';

/// Detalhamento do pedido (016): barras, itens do momento da compra, resumo, "Seu café está na
/// porta!", "Recebi meu café" e o mapa da 008 pelo "Acompanhar pedido".
class OrderDetailViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  OrderDetailViewModel({
    required this.orderId,
    required OrderDetailServer server,
    required OrderDetailCoordinator coordinator,
    FileSaver? fileSaver,
  })  : _server = server,
        _coordinator = coordinator,
        _fileSaver = fileSaver;

  final String orderId;
  final OrderDetailServer _server;
  final OrderDetailCoordinator _coordinator;
  final FileSaver? _fileSaver;

  /// Consulta com a tela aberta (016 R5).
  static const pollInterval = Duration(seconds: 5);

  static const updateFailed = 'Não foi possível atualizar agora.';
  static const chatHint = 'O chat abre quando o pedido sair para entrega.';

  Order? _order;
  String? _errorMessage;
  String? _updateError;
  Timer? _poll;
  bool _paused = false;
  bool _showDoor = false;
  bool _doorPlayed = false;
  bool _confirming = false;

  Order? get order => _order;
  String? get updateError => _updateError;

  /// A animação "Seu café está na porta!" está tocando.
  bool get showDoor => _showDoor;

  Future<void> load() async {
    _errorMessage = null;
    final error = await runBlocking(InterScreenTexts.orderDetail, () => _server.order(orderId), _apply);
    if (error != null && _order == null) _errorMessage = ErrorCatalog.resolve(error).title;
    notifyListeners();
  }

  void _apply(Order order) {
    final before = _order?.status;
    _order = order;
    // Porta: toca uma vez, na mudança com a tela aberta ou na primeira abertura depois (R7).
    if (order.status == OrderStatus.atDoor && !order.delivery.doorSeen && !_doorPlayed) {
      _doorPlayed = true;
      _showDoor = true;
      unawaited(_server.markDoorSeen(orderId).catchError((Object _) {}));
    }
    if (order.status.isClosed && !_refundPending(order)) _poll?.cancel();
    if (before != order.status) notifyListeners();
    notifyListeners();
  }

  /// Fim da animação da porta.
  void doorFinished() {
    _showDoor = false;
    notifyListeners();
  }

  void startPolling() {
    _poll?.cancel();
    final o = _order;
    if (o != null && o.status.isClosed && !_refundPending(o)) return;
    _poll = Timer.periodic(pollInterval, (_) => refresh());
  }

  /// App em segundo plano (para) e de volta (retoma e atualiza).
  void setPaused(bool paused) {
    _paused = paused;
    if (paused) {
      _poll?.cancel();
    } else {
      startPolling();
      unawaited(refresh());
    }
  }

  /// Atualização silenciosa; falha mantém o último status com o aviso (FR-018).
  Future<void> refresh() async {
    if (_paused) return;
    try {
      final o = await _server.order(orderId);
      _updateError = null;
      _apply(o);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _updateError = updateFailed;
      notifyListeners();
    } on Object {
      _updateError = updateFailed;
      notifyListeners();
    }
  }

  /// "Recebi meu café".
  Future<void> confirmReceived() async {
    if (_confirming) return;
    _confirming = true;
    notifyListeners();
    try {
      _apply(await _server.confirmReceived(orderId));
      _coordinator.showMessage(AppMessageFactory.success('Pedido entregue. Bom café!'));
    } on ApiException catch (e) {
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
      await refresh();
    } finally {
      _confirming = false;
      notifyListeners();
    }
  }

  /// "Acompanhar pedido" → mapa; ao voltar, as barras são relidas.
  Future<void> openMap() async {
    await _coordinator.openMap(orderId);
    await refresh();
  }

  void goToHome() => _coordinator.goToHome();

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

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------- 017: cancelar e reembolso

  static const cancelNotAllowed = 'Seu pedido já saiu para entrega e não pode mais ser cancelado.';
  static const cancellableStatuses = {OrderStatus.placed, OrderStatus.preparing, OrderStatus.awaitingCourier};

  bool _cancelling = false;
  bool _showCancelled = false;
  bool _refunding = false;
  String? _refundKey;

  /// A tela inteira "Pedido cancelado com sucesso." está aberta.
  bool get showCancelled => _showCancelled;

  /// "Cancelar pedido" só nas etapas da FR-001.
  bool get canCancel => cancellableStatuses.contains(_order?.status);

  /// Link "Políticas de cancelamento e reembolso" (com o botão e no "Pedido recusado").
  bool get showPoliciesLink => canCancel || _order?.status == OrderStatus.cancelled;

  /// Texto da janela de confirmação, com os valores da prévia (FR-002, FR-003).
  static String cancelMessage(CancellationQuote q) => [
        'Você recebe de volta ${money(q.refundAmount)}.',
        if (q.retainedDeliveryFee > 0) 'A taxa de entrega (${money(q.retainedDeliveryFee)}) não é devolvida.',
        if (q.retainedCancellationFee > 0)
          'Ficam retidos ${money(q.retainedCancellationFee)} (taxa de cancelamento de ${Formatters.percent(q.feePercent)}%).',
        'Veja as políticas de cancelamento e reembolso.',
      ].join('\n');

  Future<void> cancelOrder() async {
    if (_cancelling) return;
    _cancelling = true;
    notifyListeners();
    try {
      final q = await _server.cancellationQuote(orderId);
      if (!q.allowed) {
        _coordinator.showMessage(AppMessageFactory.error(cancelNotAllowed));
        await refresh();
        return;
      }
      if (!await _coordinator.confirmCancel(cancelMessage(q))) return;
      _apply(await _server.cancel(orderId));
      _showCancelled = true;
      startPolling();
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _coordinator.showMessage(
          AppMessageFactory.error(e.code == 'cancel_not_allowed' ? cancelNotAllowed : ErrorCatalog.resolve(e).title));
      await refresh();
    } finally {
      _cancelling = false;
      notifyListeners();
    }
  }

  /// "Ver pedido" da tela do cancelamento.
  void closeCancelled() {
    _showCancelled = false;
    notifyListeners();
  }

  void backToMenu() => _coordinator.backToMenu();
  void openPolicies() => _coordinator.openPolicies();

  Refund? get refund => _order?.cancellation?.refund;

  /// Reembolso ainda andando: a consulta continua com o pedido cancelado.
  static bool _refundPending(Order o) {
    final s = o.cancellation?.refund?.status;
    return s == RefundStatus.processing || s == RefundStatus.requested;
  }

  String? get refundLabel {
    final r = refund;
    if (r == null) return null;
    return switch (r.status) {
      RefundStatus.processing => 'Processando o cancelamento…',
      RefundStatus.requested => 'Reembolso solicitado',
      RefundStatus.refunded => 'Reembolsado: ${money(r.amount)}',
      RefundStatus.failed => 'Não foi possível concluir o reembolso.',
      RefundStatus.available => null,
    };
  }

  bool get canRequestRefund => refund?.status == RefundStatus.available || refund?.status == RefundStatus.failed;

  ActionButtonViewModel get refundButton => ActionButtonFactory.primary(
        label: refund?.status == RefundStatus.failed ? 'Tentar de novo' : 'Solicitar reembolso de ${money(refund?.amount ?? 0)}',
        isLoading: _refunding,
        isEnabled: !_refunding,
        onPressed: requestRefund,
      );

  /// "Solicitar reembolso": a mesma chave em toda repetição (R3).
  Future<void> requestRefund() async {
    if (_refunding) return;
    _refunding = true;
    notifyListeners();
    _refundKey ??= _server.newIdempotencyKey();
    try {
      _apply(await _server.requestRefund(orderId, _refundKey!));
      startPolling();
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(e).title));
    } finally {
      _refunding = false;
      notifyListeners();
    }
  }

  ActionButtonViewModel get cancelButton => ActionButtonFactory.secondary(
      label: 'Cancelar pedido', isEnabled: !_cancelling, onPressed: cancelOrder);

  OrderCancelledViewModel get cancelledScreen =>
      OrderCancelledFactory.make(onViewOrder: closeCancelled, onBackToMenu: backToMenu);

  // ---------------------------------------------------------------- 018: comprovante e nota

  static const downloadFailed = 'Não foi possível baixar o arquivo.';
  static const invoiceNotReady = InterScreenTexts.invoiceNotReady;

  DocumentKind? _downloading;
  DocumentKind? _failedDownload;
  bool _invoiceOpen = false;

  /// Arquivo baixando agora (loading compacto no botão).
  DocumentKind? get downloading => _downloading;

  /// Último download que falhou ('Tentar de novo', FR-015).
  DocumentKind? get failedDownload => _failedDownload;
  String? get downloadError => _failedDownload == null ? null : (_downloadErrorText ?? downloadFailed);
  String? _downloadErrorText;

  /// As opções 'PDF (DANFE)' e 'XML' estão abertas.
  bool get invoiceOpen => _invoiceOpen;

  /// Comprovante e nota só com pagamento aprovado (FR-001), inclusive depois de cancelado.
  bool get hasDocuments {
    final o = _order;
    if (o == null) return false;
    if (o.invoice != null) return true;
    final s = o.payment?.status;
    return s == PaymentStatus.approved || s == PaymentStatus.refunded;
  }

  /// 'Emitida (demonstração)' etc. (FR-006).
  String get invoiceStatusLabel => switch (_order?.invoice?.status) {
        'issued' => 'Emitida (demonstração)',
        'cancelled' => 'Cancelada (demonstração)',
        _ => 'Em processamento (demonstração)',
      };

  bool get invoiceReady {
    final s = _order?.invoice?.status;
    return s == 'issued' || s == 'cancelled';
  }

  void toggleInvoice() {
    _invoiceOpen = !_invoiceOpen;
    notifyListeners();
  }

  Future<void> download(DocumentKind kind) async {
    final saver = _fileSaver;
    if (_downloading != null || saver == null) return;
    _downloading = kind;
    _failedDownload = null;
    _downloadErrorText = null;
    notifyListeners();
    try {
      final file = await switch (kind) {
        DocumentKind.receipt => _server.receipt(orderId),
        DocumentKind.invoicePdf => _server.invoicePdf(orderId),
        DocumentKind.invoiceXml => _server.invoiceXml(orderId),
      };
      await saver.save(file);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return _coordinator.sessionExpired();
      _failedDownload = kind;
      if (e.code == 'invoice_not_ready') {
        _downloadErrorText = invoiceNotReady;
        unawaited(refresh());
      }
    } on Object {
      _failedDownload = kind;
    } finally {
      _downloading = null;
      notifyListeners();
    }
  }

  /// 'Tentar de novo' do último download.
  Future<void> retryDownload() async {
    final kind = _failedDownload;
    if (kind != null) await download(kind);
  }

  ActionButtonViewModel get receiptButton => ActionButtonFactory.secondary(
        label: 'Baixar comprovante',
        isLoading: _downloading == DocumentKind.receipt,
        isEnabled: _downloading == null,
        onPressed: () => download(DocumentKind.receipt),
      );

  ActionButtonViewModel get invoiceButton => ActionButtonFactory.secondary(
        label: 'Nota fiscal · $invoiceStatusLabel',
        isEnabled: _downloading == null,
        onPressed: toggleInvoice,
      );

  ActionButtonViewModel get invoicePdfButton => ActionButtonFactory.secondary(
        label: 'PDF (DANFE)',
        isLoading: _downloading == DocumentKind.invoicePdf,
        isEnabled: _downloading == null && invoiceReady,
        onPressed: () => download(DocumentKind.invoicePdf),
      );

  ActionButtonViewModel get invoiceXmlButton => ActionButtonFactory.secondary(
        label: 'XML',
        isLoading: _downloading == DocumentKind.invoiceXml,
        isEnabled: _downloading == null && invoiceReady,
        onPressed: () => download(DocumentKind.invoiceXml),
      );

  // ---------------------------------------------------------------- 019: avaliação

  /// "Avaliar pedido": só pedido recebido (o servidor manda `rating` só nesse caso).
  bool get canRate => _order?.rating != null;

  /// Cartão "Avalie seu pedido" enquanto houver algo sem avaliar (FR-009).
  bool get showRateInvite => _order?.rating?.hasPending ?? false;

  Future<void> openRating() async {
    await _coordinator.openRating(orderId);
    await refresh();
  }

  ActionButtonViewModel get rateButton =>
      ActionButtonFactory.secondary(label: showRateInvite ? 'Avaliar pedido' : 'Ver minhas avaliações', onPressed: openRating);

  // ---------------------------------------------------------------- derivados

  bool get isDelivery => _order?.deliveryType == DeliveryType.deliver;

  OrderStages? get stages => _order == null ? null : OrderStages.of(_order!);

  ProgressStepsViewModel? get progress {
    final s = stages;
    if (s == null || s.isFinal) return null;
    final current = s.stages.indexWhere((x) => x.state == StageState.current);
    return ProgressStepsFactory.make(labels: [for (final x in s.stages) x.label], current: current < 0 ? s.stages.length : current);
  }

  /// Status final no lugar das barras (FR-015) ou avisos da entrega.
  String? get statusMessage {
    final o = _order;
    if (o == null) return null;
    if (o.status == OrderStatus.cancelled && o.cancellation?.reason == CancelReason.refused) {
      return 'Pedido recusado. Consulte nossas políticas de reembolso.';
    }
    if (o.delivery.absentRetry) {
      return 'O entregador não encontrou você no endereço. Ele vai tentar de novo em breve.';
    }
    if (o.status == OrderStatus.delivered && o.delivery.courierDelivered && !o.delivery.customerConfirmed) {
      return 'Pedido entregue';
    }
    return stages?.finalLabel;
  }

  bool get canConfirmReceived => _order?.status == OrderStatus.atDoor && !(_order?.delivery.absentRetry ?? false);

  /// "Acompanhar pedido": só entrega em andamento.
  bool get canTrack => isDelivery && !(_order?.status.isClosed ?? true) && _order?.status != OrderStatus.awaitingPayment;

  List<OrderItemTileViewModel> get items => [
        for (final i in _order?.items ?? const <OrderLine>[])
          OrderItemTileFactory.make(
            name: i.name,
            size: i.size,
            sizeMl: i.sizeMl,
            quantity: i.quantity,
            lineTotal: i.total,
            imageUrl: i.imageUrl,
            customization: i.customizationSummary,
            artKey: i.productId,
          ),
      ];

  static String money(double v) => 'R\$ ${v.toStringAsFixed(2).replaceAll('.', ',')}';

  /// Linhas do resumo: (rótulo, valor).
  List<(String, String)> get summaryRows {
    final o = _order;
    if (o == null) return const [];
    final s = o.summary;
    return [
      ('Produtos', money(s.subtotal)),
      if (isDelivery) ('Taxa de entrega', money(s.deliveryFee)),
      if (s.coupon != null) ('Desconto (${s.coupon!.code})', '- ${money(s.coupon!.amount)}'),
      ('Total', money(s.total)),
    ];
  }

  /// "Visa •••• 4242", "Pix", "Débito".
  String get paymentLabel {
    final o = _order;
    if (o == null) return '';
    final p = o.payment;
    if (p?.cardLast4 != null) return '${CardBrand.fromApi(p!.cardBrand).label} •••• ${p.cardLast4}';
    return switch (o.paymentMethod) {
      PaymentMethod.pix => 'Pix',
      PaymentMethod.credit => 'Crédito',
      PaymentMethod.debit => 'Débito',
    };
  }

  StateViewViewModel? get contentState =>
      _errorMessage == null ? null : StateViewFactory.error(message: _errorMessage!, onRetry: load);

  TopBarViewModel get topBar => TopBarViewModel(
        title: 'Pedido ${_order?.id ?? ''}'.trim(),
        leading: ActionButtonFactory.back(onPressed: goToHome),
      );

  ActionButtonViewModel get receivedButton => ActionButtonFactory.primary(
      label: 'Recebi meu café', isLoading: _confirming, isEnabled: !_confirming, onPressed: confirmReceived);

  ActionButtonViewModel get trackButton =>
      ActionButtonFactory.secondary(label: 'Acompanhar pedido', onPressed: openMap);

  /// 029: o chat abre quando o pedido sai para entrega; depois do encerramento, só leitura.
  bool get chatOpenYet {
    final s = _order?.status;
    return s != null &&
        !const {OrderStatus.placed, OrderStatus.preparing, OrderStatus.awaitingCourier, OrderStatus.awaitingPayment, OrderStatus.notPaid}
            .contains(s);
  }

  ActionButtonViewModel get chatButton => ActionButtonFactory.secondary(
      label: _order?.status.isClosed == true ? 'Ver conversa' : 'Chat com o entregador',
      isEnabled: chatOpenYet,
      onPressed: () => _coordinator.openChat(orderId));
}

/// Arquivos do pedido (018).
enum DocumentKind { receipt, invoicePdf, invoiceXml }
