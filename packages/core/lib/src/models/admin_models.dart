import 'package:flutter/foundation.dart';

import 'models.dart';

/// Índices do dia do Painel de ADM (024 FR-003), no fuso de Palmas-TO.
@immutable
class AdminDashboard {
  const AdminDashboard({
    required this.salesToday,
    required this.ordersToday,
    required this.openOrders,
    required this.pendingReviews,
    required this.computedAt,
  });

  /// Pago nos pedidos aprovados do dia, menos os reembolsos concluídos no dia (R$).
  final double salesToday;
  final int ordersToday;
  final int openOrders;
  final int pendingReviews;
  final DateTime computedAt;

  factory AdminDashboard.fromJson(Json json) => AdminDashboard(
        salesToday: (json['salesToday'] as num).toDouble(),
        ordersToday: (json['ordersToday'] as num).toInt(),
        openOrders: (json['openOrders'] as num).toInt(),
        pendingReviews: (json['pendingReviews'] as num).toInt(),
        computedAt: DateTime.parse(json['computedAt'] as String),
      );
}

/// Filtro da lista de pedidos do ADM (024 FR-004).
enum AdminOrderFilter {
  today('today'),
  open('open'),
  all('all');

  const AdminOrderFilter(this.apiValue);
  final String apiValue;
}

/// Um pedido na lista do ADM.
@immutable
class AdminOrderSummary {
  const AdminOrderSummary({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.status,
    required this.deliveryType,
    required this.paymentMethod,
    required this.total,
    required this.customerName,
    required this.itemsSummary,
  });

  final String id;
  final String number;
  final DateTime createdAt;
  final OrderStatus status;
  final DeliveryType deliveryType;
  final PaymentMethod paymentMethod;
  final double total;

  /// "Cliente" quando a conta foi excluída.
  final String customerName;
  final String itemsSummary;

  factory AdminOrderSummary.fromJson(Json json) => AdminOrderSummary(
        id: json['id'] as String,
        number: json['number'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        status: OrderStatus.fromApi(json['status'] as String),
        deliveryType: DeliveryType.fromApi(json['deliveryType'] as String),
        paymentMethod: PaymentMethod.fromApi(json['paymentMethod'] as String?),
        total: (json['total'] as num).toDouble(),
        customerName: json['customerName'] as String,
        itemsSummary: json['itemsSummary'] as String,
      );
}

/// Página de uma lista do ADM: 20 por vez, `nextCursor` nulo no fim.
@immutable
class AdminPage<T> {
  const AdminPage({required this.items, this.nextCursor});
  final List<T> items;
  final String? nextCursor;
}

/// Uma etapa do pedido com a hora (024, detalhe).
@immutable
class AdminOrderStep {
  const AdminOrderStep(this.step, this.at);

  /// `placed`, `on_the_way`, `at_door`, `courier_marked`, `customer_confirmed`, `closed`, `cancelled`.
  final String step;
  final DateTime at;
}

/// Detalhe do pedido para o ADM, só de leitura (024 FR-004).
@immutable
class AdminOrder {
  const AdminOrder({
    required this.order,
    required this.customerName,
    this.customerUsername,
    this.courierMark,
    this.reviewReason,
    this.reviewDecided = false,
    this.timeline = const [],
    this.courierId,
    this.courierName,
    this.assignedByAdmin = false,
  });

  /// 028: entregador que pegou ou foi designado (`null` = ninguém ainda).
  final String? courierId;
  final String? courierName;
  final bool assignedByAdmin;

  /// O pedido como o cliente vê (cartão só com os 4 últimos).
  final Order order;
  final String customerName;
  final String? customerUsername;

  /// Marcação do entregador: `delivered`, `absent` ou `refused`.
  final String? courierMark;

  /// Motivo da análise humana (016 FR-028), se o pedido entrou na fila.
  final String? reviewReason;
  final bool reviewDecided;
  final List<AdminOrderStep> timeline;

  factory AdminOrder.fromJson(Json json) {
    final customer = json['customer'] as Json? ?? const {};
    final review = json['review'] as Json?;
    final courier = json['assignedCourier'] as Json?;
    return AdminOrder(
      order: Order.fromJson(json),
      customerName: (customer['name'] as String?) ?? 'Cliente',
      customerUsername: customer['username'] as String?,
      courierMark: json['courierMark'] as String?,
      reviewReason: review?['reason'] as String?,
      reviewDecided: review?['decided'] == true,
      courierId: courier?['id'] as String?,
      courierName: courier?['name'] as String?,
      assignedByAdmin: courier?['assignedByAdmin'] == true,
      timeline: [
        for (final s in (json['timeline'] as List? ?? const []).cast<Json>())
          AdminOrderStep(s['step'] as String, DateTime.parse(s['at'] as String)),
      ],
    );
  }
}

/// Uma linha do registro de ações (024 FR-006). O antes e o depois são montados pelo servidor e
/// mostrados sempre como texto.
@immutable
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.adminUsername,
    required this.action,
    required this.targetType,
    required this.createdAt,
    this.adminId,
    this.targetId,
    this.before,
    this.after,
  });

  final String id;
  final String? adminId;
  final String adminUsername;

  /// `demo.advance`, `product.update`, `user.suspend`...
  final String action;
  final String targetType;
  final String? targetId;
  final Json? before;
  final Json? after;
  final DateTime createdAt;

  /// Prefixo do tipo (`demo`, `product`, `user`...): o filtro "tipo" do registro.
  String get type => action.split('.').first;

  factory AuditEntry.fromJson(Json json) => AuditEntry(
        id: json['id'] as String,
        adminId: json['adminId'] as String?,
        adminUsername: json['adminUsername'] as String,
        action: json['action'] as String,
        targetType: json['targetType'] as String,
        targetId: json['targetId'] as String?,
        before: json['before'] as Json?,
        after: json['after'] as Json?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// Tipos do filtro do registro (enum do contrato).
const auditTypes = ['demo', 'product', 'promotion', 'coupon', 'fee', 'review', 'user', 'rating', 'courier'];

/// A aba Demonstração (024 FR-013): ligada com `DEMO_MODE=true`.
@immutable
class AdminDemoInfo {
  const AdminDemoInfo({required this.enabled, required this.operations});
  final bool enabled;
  final List<String> operations;

  factory AdminDemoInfo.fromJson(Json json) => AdminDemoInfo(
        enabled: json['enabled'] == true,
        operations: (json['operations'] as List? ?? const []).cast<String>(),
      );
}
