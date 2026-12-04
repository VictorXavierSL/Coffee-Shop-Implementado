import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import '../../app/admin_format.dart';
import '../../app/inter_screens/error_catalog.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_order_detail_coordinator.dart';
import 'admin_order_detail_server.dart';

/// Detalhe do pedido para o ADM, só de leitura (024 FR-004): itens com a personalização, valores,
/// etapa, pagamento sem dados de cartão, entrega e o histórico de etapas.
class AdminOrderDetailViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  AdminOrderDetailViewModel({
    required this.orderId,
    required AdminOrderDetailServer server,
    required AdminOrderDetailCoordinator coordinator,
  })  : _server = server,
        _coordinator = coordinator;

  final String orderId;
  final AdminOrderDetailServer _server;
  final AdminOrderDetailCoordinator _coordinator;

  AdminOrder? _order;
  AdminOrder? get order => _order;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.orderDetail, () => _server.order(orderId), (AdminOrder o) {
      _order = o;
      notifyListeners();
    });
    if (error == null) return;
    if (error.code == 'forbidden') {
      _coordinator.accessDenied();
    } else if (error.statusCode == 401) {
      _coordinator.sessionExpired();
    } else {
      _coordinator.showMessage(AppMessageFactory.error(ErrorCatalog.resolve(error).title));
    }
  }

  static const noCouriers = 'Nenhum entregador ativo para designar.';
  static const assigned = 'Entregador designado.';

  /// 028 US4: só entrega ainda não concluída, antes de chegar à porta.
  bool get canAssign {
    final o = _order?.order;
    if (o == null || o.deliveryType != DeliveryType.deliver) return false;
    return const {OrderStatus.placed, OrderStatus.preparing, OrderStatus.awaitingCourier, OrderStatus.onTheWay}
        .contains(o.status);
  }

  String get assignLabel => _order?.courierId == null ? 'Designar entregador' : 'Redesignar entregador';

  /// Escolhe entre os entregadores ativos e designa (limite de 3 e auditoria no servidor).
  Future<void> assignCourier() async {
    final List<AdminUserRow> couriers;
    try {
      couriers = await _server.couriers();
    } on ApiException catch (e) {
      return _fail(e);
    }
    if (couriers.isEmpty) return _coordinator.showMessage(AppMessageFactory.error(noCouriers));
    final picked = await _coordinator.chooseCourier([for (final c in couriers) (c.id, '${c.name} (@${c.username})')]);
    if (picked == null) return;
    final error = await runBlocking(InterScreenTexts.adminSaving, () => _server.assignCourier(orderId, picked), (AdminOrder o) {
      _order = o;
      notifyListeners();
    }, isRead: false);
    if (error != null) return _fail(error);
    _coordinator.showMessage(AppMessageFactory.success(assigned));
  }

  void _fail(ApiException e) {
    if (e.code == 'forbidden') return _coordinator.accessDenied();
    if (e.statusCode == 401) return _coordinator.sessionExpired();
    _coordinator.showMessage(AppMessageFactory.error(e.statusCode == 409 ? e.message : ErrorCatalog.resolve(e).title));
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

  TopBarViewModel get topBar =>
      TopBarFactory.back(title: 'Pedido ${AdminFormat.orderNumber(orderId)}', onBack: _coordinator.close);

  List<SummaryRowViewModel> get headerRows {
    final a = _order;
    if (a == null) return const [];
    final o = a.order;
    return [
      SummaryRowFactory.line(label: 'Cliente', value: a.customerUsername == null ? a.customerName : '${a.customerName} (@${a.customerUsername})'),
      SummaryRowFactory.line(label: 'Feito em', value: AdminFormat.dateTime(o.createdAt)),
      SummaryRowFactory.line(label: 'Etapa', value: AdminFormat.status(o.status)),
    ];
  }

  List<SummaryRowViewModel> get itemRows {
    final o = _order?.order;
    if (o == null) return const [];
    return [
      for (final l in o.items)
        SummaryRowFactory.line(
          label: '${l.quantity}× ${l.name} (${l.size})${l.customizationSummary == null ? '' : ' · ${l.customizationSummary}'}',
          value: Formatters.money(l.total),
        ),
    ];
  }

  List<SummaryRowViewModel> get valueRows {
    final s = _order?.order.summary;
    if (s == null) return const [];
    return [
      SummaryRowFactory.line(label: 'Subtotal', value: Formatters.money(s.subtotal)),
      SummaryRowFactory.line(label: 'Entrega', value: Formatters.money(s.deliveryFee)),
      if (s.discount > 0) SummaryRowFactory.line(label: s.discountLabel ?? 'Desconto', value: '− ${Formatters.money(s.discount)}'),
      SummaryRowFactory.total(label: 'Total', value: Formatters.money(s.total)),
    ];
  }

  /// Pagamento: forma e situação; dados do cartão não aparecem para o ADM.
  List<SummaryRowViewModel> get paymentRows {
    final o = _order?.order;
    if (o == null) return const [];
    final p = o.payment;
    return [
      SummaryRowFactory.line(label: 'Forma', value: o.paymentMethod.label),
      if (p != null) SummaryRowFactory.line(label: 'Situação', value: _payment(p.status)),
      if (p?.reason != null) SummaryRowFactory.line(label: 'Motivo', value: p!.reason!),
    ];
  }

  static String _payment(PaymentStatus s) => switch (s) {
        PaymentStatus.pending => 'Aguardando o banco',
        PaymentStatus.approved => 'Aprovado',
        PaymentStatus.declined => 'Recusado',
        PaymentStatus.refunded => 'Estornado',
        PaymentStatus.expired => 'Pix vencido',
        PaymentStatus.cancelled => 'Cancelado',
      };

  List<SummaryRowViewModel> get deliveryRows {
    final a = _order;
    if (a == null) return const [];
    final o = a.order;
    return [
      SummaryRowFactory.line(label: 'Tipo', value: o.deliveryType == DeliveryType.deliver ? 'Entrega' : 'Retirada'),
      if (o.address != null) SummaryRowFactory.line(label: 'Endereço', value: o.address!.line),
      if (a.courierName != null)
        SummaryRowFactory.line(
            label: 'Entregador', value: '${a.courierName}${a.assignedByAdmin ? ' (designada pelo ADM)' : ''}') // 028
      else if (o.courier != null)
        SummaryRowFactory.line(label: 'Entregador', value: o.courier!.name),
      if (a.courierMark != null) SummaryRowFactory.line(label: 'Marcação', value: AdminFormat.courierMark(a.courierMark!)),
      if (a.reviewReason != null)
        SummaryRowFactory.line(label: 'Análise', value: '${a.reviewReason}${a.reviewDecided ? ' (decidida)' : ' (pendente)'}'),
    ];
  }

  List<SummaryRowViewModel> get timelineRows => [
        for (final s in _order?.timeline ?? const <AdminOrderStep>[])
          SummaryRowFactory.line(label: AdminFormat.step(s.step), value: AdminFormat.dateTime(s.at)),
      ];
}
