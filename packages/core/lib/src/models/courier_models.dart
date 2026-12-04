import 'package:flutter/foundation.dart';

import 'models.dart';

/// Entrega esperando entregador (028 US1): sem dados pessoais.
@immutable
class CourierAvailable {
  const CourierAvailable({
    required this.orderId,
    required this.district,
    required this.itemCount,
    required this.waitingMinutes,
    this.distanceM,
  });
  final String orderId;
  final String district;
  final int? distanceM;
  final int itemCount;
  final int waitingMinutes;

  factory CourierAvailable.fromJson(Json json) => CourierAvailable(
        orderId: json['orderId'] as String,
        district: json['district'] as String? ?? 'Outros',
        distanceM: (json['distanceM'] as num?)?.toInt(),
        itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
        waitingMinutes: (json['waitingMinutes'] as num?)?.toInt() ?? 0,
      );
}

@immutable
class CourierItem {
  const CourierItem({required this.name, required this.size, required this.quantity, this.customization});
  final String name;
  final String size;
  final int quantity;
  final String? customization;

  factory CourierItem.fromJson(Json json) => CourierItem(
        name: json['name'] as String,
        size: json['size'] as String,
        quantity: (json['quantity'] as num).toInt(),
        customization: json['customization'] as String?,
      );
}

/// Entrega do entregador. Primeiro nome e endereço só enquanto está em andamento (FR-010).
@immutable
class CourierDelivery {
  const CourierDelivery({
    required this.orderId,
    required this.number,
    required this.status,
    required this.district,
    required this.items,
    this.assignedByAdmin = false,
    this.mark,
    this.customerFirstName,
    this.address,
    this.destination,
    this.canReturn = false,
    this.retryAvailable = false,
  });
  final String orderId;
  final String number;
  final OrderStatus status;
  final String district;
  final List<CourierItem> items;
  final bool assignedByAdmin;

  /// `delivered`, `absent` ou `refused`.
  final String? mark;
  final String? customerFirstName;
  final String? address;
  final MapPoint? destination;
  final bool canReturn;
  final bool retryAvailable;

  bool get onTheWay => status == OrderStatus.onTheWay;
  bool get atDoor => status == OrderStatus.atDoor;

  factory CourierDelivery.fromJson(Json json) {
    final dest = json['destination'] as Json?;
    return CourierDelivery(
      orderId: json['orderId'] as String,
      number: json['number'] as String? ?? '',
      status: OrderStatus.fromApi(json['status'] as String),
      district: json['district'] as String? ?? 'Outros',
      items: [for (final i in (json['items'] as List? ?? const [])) CourierItem.fromJson(i as Json)],
      assignedByAdmin: json['assignedByAdmin'] == true,
      mark: json['mark'] as String?,
      customerFirstName: json['customerFirstName'] as String?,
      address: json['address'] as String?,
      destination: dest == null ? null : MapPoint.fromJson(dest),
      canReturn: json['canReturn'] == true,
      retryAvailable: json['retryAvailable'] == true,
    );
  }
}

/// Resultado de uma entrega concluída (só data, bairro e resultado).
enum CourierResult {
  received('received', 'Cliente recebeu'),
  absent('absent', 'Cliente ausente'),
  refused('refused', 'Recusado'),
  cancelled('cancelled', 'Cancelado');

  const CourierResult(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static CourierResult fromApi(String v) => values.firstWhere((r) => r.apiValue == v, orElse: () => cancelled);
}

@immutable
class CourierHistoryItem {
  const CourierHistoryItem({required this.date, required this.district, required this.result});
  final DateTime date;
  final String district;
  final CourierResult result;

  factory CourierHistoryItem.fromJson(Json json) => CourierHistoryItem(
        date: DateTime.parse(json['date'] as String),
        district: json['district'] as String? ?? 'Outros',
        result: CourierResult.fromApi(json['result'] as String),
      );
}

/// Marcação do entregador (028 R5).
enum CourierMarkKind {
  arrived('arrived'),
  received('received'),
  absent('absent'),
  refused('refused'),
  retry('retry');

  const CourierMarkKind(this.apiValue);
  final String apiValue;

  static CourierMarkKind fromApi(String v) => values.firstWhere((k) => k.apiValue == v);
}
