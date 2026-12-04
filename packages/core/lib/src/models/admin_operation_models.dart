import 'package:flutter/foundation.dart';

import 'models.dart';

/// Situação do produto no cardápio (025 R1).
enum ProductStatus {
  active('active', 'Ativo'),
  unavailable('unavailable', 'Indisponível'),
  archived('archived', 'Arquivado');

  const ProductStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static ProductStatus fromApi(String? v) => values.firstWhere((s) => s.apiValue == v, orElse: () => active);
}

/// Tamanho com preço e custo; [loss] quando o custo passa do preço ("Este tamanho dá prejuízo.").
@immutable
class AdminProductSize {
  const AdminProductSize({required this.code, required this.price, required this.cost, this.ml, this.loss = false});
  final String code;
  final double price;
  final double cost;
  final int? ml;
  final bool loss;

  factory AdminProductSize.fromJson(Json j) => AdminProductSize(
        code: j['code'] as String,
        price: (j['price'] as num).toDouble(),
        cost: (j['cost'] as num).toDouble(),
        ml: (j['ml'] as num?)?.toInt(),
        loss: j['loss'] == true,
      );

  Json toJson() => {'code': code, 'price': price, 'cost': cost, if (ml != null) 'ml': ml};
}

@immutable
class AdminProduct {
  const AdminProduct({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.status,
    required this.sizes,
    this.imageUrl,
    this.extras = const [],
    this.sold = false,
    this.beanId,
    this.profile,
    this.hasMilk = false,
  });
  final String id;
  final String categoryId;
  final String name;
  final String subtitle;
  final String description;
  final ProductStatus status;
  final List<AdminProductSize> sizes;
  final String? imageUrl;
  final List<String> extras;

  /// Já vendido: não pode ser excluído, só arquivado.
  final bool sold;

  /// Grão, índices de sabor e leite (025 FR-002).
  final String? beanId;
  final SensoryProfile? profile;
  final bool hasMilk;

  factory AdminProduct.fromJson(Json j) => AdminProduct(
        id: j['id'] as String,
        categoryId: j['categoryId'] as String,
        name: j['name'] as String,
        subtitle: (j['subtitle'] as String?) ?? '',
        description: (j['description'] as String?) ?? '',
        status: ProductStatus.fromApi(j['status'] as String?),
        sizes: [for (final s in (j['sizes'] as List? ?? const [])) AdminProductSize.fromJson(s as Json)],
        imageUrl: j['imageUrl'] as String?,
        extras: [for (final e in (j['extras'] as List? ?? const [])) e as String],
        sold: j['sold'] == true,
        beanId: j['beanId'] as String?,
        profile: j['profile'] is Json ? SensoryProfile.fromJson(j['profile'] as Json) : null,
        hasMilk: j['hasMilk'] == true,
      );
}

@immutable
class AdminCategory {
  const AdminCategory({required this.id, required this.name, required this.position, this.products = 0});
  final String id;
  final String name;
  final int position;
  final int products;

  factory AdminCategory.fromJson(Json j) => AdminCategory(
        id: j['id'] as String,
        name: j['name'] as String,
        position: (j['position'] as num?)?.toInt() ?? 0,
        products: (j['products'] as num?)?.toInt() ?? 0,
      );
}

@immutable
class AdminExtra {
  const AdminExtra({
    required this.id,
    required this.name,
    required this.price,
    required this.cost,
    required this.maxQuantity,
    required this.isAvailable,
    this.loss = false,
  });
  final String id;
  final String name;
  final double price;
  final double cost;
  final int maxQuantity;
  final bool isAvailable;
  final bool loss;

  factory AdminExtra.fromJson(Json j) => AdminExtra(
        id: j['id'] as String,
        name: j['name'] as String,
        price: (j['price'] as num).toDouble(),
        cost: (j['cost'] as num).toDouble(),
        maxQuantity: (j['maxQuantity'] as num).toInt(),
        isAvailable: j['isAvailable'] == true,
        loss: j['loss'] == true,
      );
}

/// Compatibilidade do cupom (025 R3): cada grupo vazio = sem restrição; os grupos se somam por "e".
@immutable
class CouponCompatibility {
  const CouponCompatibility({this.categories = const [], this.sizes = const [], this.products = const []});
  final List<String> categories;
  final List<String> sizes;
  final List<String> products;

  bool get isEmpty => categories.isEmpty && sizes.isEmpty && products.isEmpty;

  factory CouponCompatibility.fromJson(Json? j) => CouponCompatibility(
        categories: [for (final c in (j?['categories'] as List? ?? const [])) c as String],
        sizes: [for (final s in (j?['sizes'] as List? ?? const [])) s as String],
        products: [for (final p in (j?['products'] as List? ?? const [])) p as String],
      );

  Json toJson() => {'categories': categories, 'sizes': sizes, 'products': products};
}

@immutable
class AdminCoupon {
  const AdminCoupon({
    required this.id,
    required this.code,
    required this.kind,
    required this.value,
    required this.startsAt,
    required this.endsAt,
    required this.rule,
    required this.compatibility,
    this.minProductsTotal,
    this.isPublic = true,
    this.firstOrderOnly = false,
    this.uses = 0,
    this.discountTotal = 0,
    this.locked = false,
  });
  final String id;
  final String code;

  /// `percent` ou `fixed`.
  final String kind;
  final double value;
  final double? minProductsTotal;
  final DateTime startsAt;
  final DateTime endsAt;
  final String rule;
  final CouponCompatibility compatibility;
  final bool isPublic;
  final bool firstOrderOnly;
  final int uses;
  final double discountTotal;

  /// Já usado: só encurtar a validade e mudar o texto (R4).
  final bool locked;

  factory AdminCoupon.fromJson(Json j) => AdminCoupon(
        id: j['id'] as String,
        code: j['code'] as String,
        kind: j['kind'] as String,
        value: (j['value'] as num).toDouble(),
        minProductsTotal: (j['minProductsTotal'] as num?)?.toDouble(),
        startsAt: DateTime.parse(j['startsAt'] as String),
        endsAt: DateTime.parse(j['endsAt'] as String),
        rule: (j['rule'] as String?) ?? '',
        compatibility: CouponCompatibility.fromJson(j['compatibility'] as Json?),
        isPublic: j['isPublic'] != false,
        firstOrderOnly: j['firstOrderOnly'] == true,
        uses: (j['uses'] as num?)?.toInt() ?? 0,
        discountTotal: (j['discountTotal'] as num?)?.toDouble() ?? 0,
        locked: j['locked'] == true,
      );
}

@immutable
class AdminPromotion {
  const AdminPromotion({
    required this.id,
    required this.tag,
    required this.title,
    this.rule,
    this.startsAt,
    this.endsAt,
    this.couponId,
  });
  final String id;
  final String tag;
  final String title;
  final String? rule;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? couponId;

  factory AdminPromotion.fromJson(Json j) => AdminPromotion(
        id: j['id'] as String,
        tag: (j['tag'] as String?) ?? 'Promo',
        title: j['title'] as String,
        rule: j['rule'] as String?,
        startsAt: j['startsAt'] == null ? null : DateTime.parse(j['startsAt'] as String),
        endsAt: j['endsAt'] == null ? null : DateTime.parse(j['endsAt'] as String),
        couponId: j['couponId'] as String?,
      );
}

/// Taxas (025 US3): entrega pela distância e cancelamento depois do preparo.
@immutable
class Fees {
  const Fees({
    required this.deliveryBase,
    required this.deliveryBaseKm,
    required this.deliveryPerKm,
    required this.deliveryMax,
    required this.cancellationPercent,
    this.updatedBy,
    this.updatedAt,
  });
  final double deliveryBase;
  final double deliveryBaseKm;
  final double deliveryPerKm;
  final double deliveryMax;
  final double cancellationPercent;
  final String? updatedBy;
  final DateTime? updatedAt;

  factory Fees.fromJson(Json j) => Fees(
        deliveryBase: (j['deliveryBase'] as num).toDouble(),
        deliveryBaseKm: (j['deliveryBaseKm'] as num).toDouble(),
        deliveryPerKm: (j['deliveryPerKm'] as num).toDouble(),
        deliveryMax: (j['deliveryMax'] as num).toDouble(),
        cancellationPercent: (j['cancellationPercent'] as num).toDouble(),
        updatedBy: j['updatedBy'] as String?,
        updatedAt: j['updatedAt'] == null ? null : DateTime.parse(j['updatedAt'] as String),
      );

  Json toJson() => {
        'deliveryBase': deliveryBase,
        'deliveryBaseKm': deliveryBaseKm,
        'deliveryPerKm': deliveryPerKm,
        'deliveryMax': deliveryMax,
        'cancellationPercent': cancellationPercent,
      };
}

/// Item da fila de revisões (025 US4).
@immutable
class ReviewQueueItem {
  const ReviewQueueItem({
    required this.orderId,
    required this.reason,
    required this.priority,
    required this.enteredAt,
    required this.customerName,
    required this.total,
    required this.decisions,
  });
  final String orderId;

  /// `divergence`, `not_received`, `refused` ou `awaiting_confirmation`.
  final String reason;
  final int priority;
  final DateTime enteredAt;
  final String customerName;
  final double total;
  final List<String> decisions;

  factory ReviewQueueItem.fromJson(Json j) => ReviewQueueItem(
        orderId: j['orderId'] as String,
        reason: j['reason'] as String,
        priority: (j['priority'] as num).toInt(),
        enteredAt: DateTime.parse(j['enteredAt'] as String),
        customerName: (j['customerName'] as String?) ?? 'Cliente',
        total: (j['total'] as num).toDouble(),
        decisions: [for (final d in (j['decisions'] as List? ?? const [])) d as String],
      );
}

@immutable
class ReviewDetail {
  const ReviewDetail({
    required this.orderId,
    required this.reason,
    required this.enteredAt,
    required this.decisions,
    required this.customerName,
    this.decision,
    this.note,
    this.decidedBy,
    this.decidedAt,
    this.courierMark,
    this.customerConfirmedAt,
    this.order,
  });
  final String orderId;
  final String reason;
  final DateTime enteredAt;
  final List<String> decisions;
  final String customerName;
  final String? decision;
  final String? note;
  final String? decidedBy;
  final DateTime? decidedAt;
  final String? courierMark;
  final DateTime? customerConfirmedAt;
  final Order? order;

  bool get isDecided => decidedAt != null;

  factory ReviewDetail.fromJson(Json j) => ReviewDetail(
        orderId: j['orderId'] as String,
        reason: j['reason'] as String,
        enteredAt: DateTime.parse(j['enteredAt'] as String),
        decisions: [for (final d in (j['decisions'] as List? ?? const [])) d as String],
        customerName: ((j['customer'] as Json?)?['name'] as String?) ?? 'Cliente',
        decision: j['decision'] as String?,
        note: j['note'] as String?,
        decidedBy: j['decidedBy'] as String?,
        decidedAt: j['decidedAt'] == null ? null : DateTime.parse(j['decidedAt'] as String),
        courierMark: j['courierMark'] as String?,
        customerConfirmedAt: j['customerConfirmedAt'] == null ? null : DateTime.parse(j['customerConfirmedAt'] as String),
        order: j['order'] is Json ? Order.fromJson(j['order'] as Json) : null,
      );
}
