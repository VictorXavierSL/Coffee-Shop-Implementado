import 'package:flutter/foundation.dart';

import 'models.dart';

/// Situação da conta (026 R1; 030).
enum AccountStatus {
  active('active', 'Ativa'),
  suspended('suspended', 'Suspensa'),
  underReview('under_review', 'Em análise');

  const AccountStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static AccountStatus fromApi(String? v) => values.firstWhere((s) => s.apiValue == v, orElse: () => active);
}

/// Papel da conta como o ADM vê.
enum AdminRole {
  client('cliente', 'Cliente'),
  admin('adm', 'ADM'),
  courier('entregador', 'Entregador');

  const AdminRole(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static AdminRole fromApi(String? v) => values.firstWhere((r) => r.apiValue == v, orElse: () => client);
}

@immutable
class AdminUserRow {
  const AdminUserRow({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.role,
    required this.status,
    required this.locked,
  });
  final String id;
  final String name;
  final String username;
  final String email;
  final AdminRole role;
  final AccountStatus status;

  /// Bloqueada por tentativas (005).
  final bool locked;

  factory AdminUserRow.fromJson(Json j) => AdminUserRow(
        id: j['id'] as String,
        name: j['name'] as String,
        username: j['username'] as String,
        email: j['email'] as String,
        role: AdminRole.fromApi(j['role'] as String?),
        status: AccountStatus.fromApi(j['status'] as String?),
        locked: j['locked'] == true,
      );
}

@immutable
class AdminUserPage {
  const AdminUserPage({required this.items, this.nextCursor});
  final List<AdminUserRow> items;
  final String? nextCursor;

  factory AdminUserPage.fromJson(Json j) => AdminUserPage(
        items: [for (final i in (j['items'] as List? ?? const [])) AdminUserRow.fromJson(i as Json)],
        nextCursor: j['nextCursor'] as String?,
      );
}

/// Uma ação de ADM sobre a conta (histórico da ficha).
@immutable
class AdminUserEvent {
  const AdminUserEvent({required this.action, required this.createdAt, this.adminUsername});
  final String action;
  final String? adminUsername;
  final DateTime createdAt;

  factory AdminUserEvent.fromJson(Json j) => AdminUserEvent(
        action: j['action'] as String,
        adminUsername: j['adminUsername'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// Contadores do entregador (028; 0 até a 028).
@immutable
class CourierCounters {
  const CourierCounters({this.inProgress = 0, this.deliveredToday = 0, this.absent30d = 0});
  final int inProgress;
  final int deliveredToday;
  final int absent30d;

  factory CourierCounters.fromJson(Json j) => CourierCounters(
        inProgress: (j['inProgress'] as num?)?.toInt() ?? 0,
        deliveredToday: (j['deliveredToday'] as num?)?.toInt() ?? 0,
        absent30d: (j['absent30d'] as num?)?.toInt() ?? 0,
      );
}

/// Ficha mínima (026 FR-002): sem senha, token, cartão nem endereço.
@immutable
class AdminUserDetail {
  const AdminUserDetail({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.provider,
    required this.createdAt,
    required this.status,
    required this.role,
    required this.orders,
    required this.hasPassword,
    required this.locked,
    this.lastLoginAt,
    this.statusReason,
    this.statusBy,
    this.statusAt,
    this.reviewNote,
    this.history = const [],
    this.counters,
    this.codeSent = false,
  });
  final String id;
  final String name;
  final String username;
  final String email;
  final String provider;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final AccountStatus status;
  final String? statusReason;
  final String? statusBy;
  final DateTime? statusAt;
  final String? reviewNote;
  final AdminRole role;
  final int orders;
  final bool hasPassword;
  final bool locked;
  final List<AdminUserEvent> history;
  final CourierCounters? counters;

  /// `PUT role`: conta de equipe sem senha recebeu o código da 005.
  final bool codeSent;

  static DateTime? _date(Object? v) => v is String ? DateTime.parse(v) : null;

  factory AdminUserDetail.fromJson(Json j) => AdminUserDetail(
        id: j['id'] as String,
        name: j['name'] as String,
        username: j['username'] as String,
        email: j['email'] as String,
        provider: (j['provider'] as String?) ?? 'password',
        createdAt: _date(j['createdAt']) ?? DateTime.utc(2026),
        lastLoginAt: _date(j['lastLoginAt']),
        status: AccountStatus.fromApi(j['status'] as String?),
        statusReason: j['statusReason'] as String?,
        statusBy: j['statusBy'] as String?,
        statusAt: _date(j['statusAt']),
        reviewNote: j['reviewNote'] as String?,
        role: AdminRole.fromApi(j['role'] as String?),
        orders: (j['orders'] as num?)?.toInt() ?? 0,
        hasPassword: j['hasPassword'] == true,
        locked: j['locked'] == true,
        history: [for (final h in (j['history'] as List? ?? const [])) AdminUserEvent.fromJson(h as Json)],
        counters: j['counters'] is Json ? CourierCounters.fromJson(j['counters'] as Json) : null,
        codeSent: j['codeSent'] == true,
      );
}

/// Avaliação na moderação (026 US5): de café (`product`) ou do pedido (`order`).
@immutable
class AdminRating {
  const AdminRating({
    required this.id,
    required this.kind,
    required this.authorName,
    required this.rating,
    required this.createdAt,
    required this.blocked,
    required this.featured,
    this.productId,
    this.productName,
    this.orderId,
    this.comment,
    this.blockReason,
  });
  final String id;
  final String kind;
  final String? productId;
  final String? productName;
  final String? orderId;
  final String authorName;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final bool blocked;
  final bool featured;
  final String? blockReason;

  bool get isProduct => kind == 'product';

  factory AdminRating.fromJson(Json j) => AdminRating(
        id: j['id'] as String,
        kind: (j['kind'] as String?) ?? 'product',
        productId: j['productId'] as String?,
        productName: j['productName'] as String?,
        orderId: j['orderId'] as String?,
        authorName: (j['authorName'] as String?) ?? 'Cliente',
        rating: (j['rating'] as num).toInt(),
        comment: j['comment'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
        blocked: j['blocked'] == true,
        featured: j['featured'] == true,
        blockReason: j['blockReason'] as String?,
      );
}

@immutable
class AdminRatingPage {
  const AdminRatingPage({required this.items, this.nextCursor});
  final List<AdminRating> items;
  final String? nextCursor;

  factory AdminRatingPage.fromJson(Json j) => AdminRatingPage(
        items: [for (final i in (j['items'] as List? ?? const [])) AdminRating.fromJson(i as Json)],
        nextCursor: j['nextCursor'] as String?,
      );
}
