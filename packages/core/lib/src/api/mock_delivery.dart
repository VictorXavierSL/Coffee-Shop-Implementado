import '../models/models.dart';
import 'api_client.dart';
import 'mock_database.dart';

/// Detalhamento e encerramento da entrega no simulador (016), com as mesmas regras do servidor
/// (`DeliveryClosing`, `RefundPolicy`). Os dados internos (marcação do entregador, fila) ficam
/// fora do JSON do pedido; só o `delivery` público é atualizado.
class MockDelivery {
  MockDelivery(this._db);
  final MockDatabase _db;

  /// Prazo das confirmações (`DELIVERY_CONFIRM_TIMEOUT_MIN`).
  Duration timeout = const Duration(minutes: 60);

  /// id do pedido → estado interno.
  final _state = <String, _Closing>{};

  /// Fila de análise (interna): id → decidida?
  final _reviews = <String, bool>{};

  void reset() {
    _state.clear();
    _reviews.clear();
  }

  static const deliveryChain = ['placed', 'preparing', 'awaiting_courier', 'on_the_way', 'at_door'];
  static const pickUpChain = ['placed', 'preparing', 'ready_for_pickup', 'picked_up'];

  _Closing _of(String id) => _state.putIfAbsent(id, _Closing.new);

  /// Análises sem decisão (índice do Painel de ADM, 024).
  int get pendingReviews => _reviews.values.where((decided) => !decided).length;

  /// O que só o ADM vê do pedido (024): marcação do entregador, análise e etapas. O motivo da
  /// análise sai da marcação (o simulador não guarda a fila com o motivo, como o servidor).
  Json adminExtras(Json order) {
    final id = order['id'] as String;
    final c = _state[id];
    final decided = _reviews[id];
    final reason = reasonOf(id);
    String? at(DateTime? d) => d?.toUtc().toIso8601String();
    final cancellation = order['cancellation'] as Json?;
    return {
      'courierMark': c?.courierMark,
      'review': decided == null ? null : {'reason': reason, 'decided': decided, 'decision': null},
      'timeline': [
        for (final s in [
          ('placed', order['createdAt'] as String?),
          ('on_the_way', _db.map.outAt[id]),
          ('at_door', at(c?.atDoorAt)),
          ('courier_marked', at(c?.courierAt)),
          ('customer_confirmed', at(c?.customerAt)),
          ('cancelled', cancellation?['cancelledAt'] as String?),
        ])
          if (s.$2 != null) {'step': s.$1, 'at': s.$2},
      ],
    };
  }

  /// Campos da 1.4.0 num pedido novo (ou do seed).
  static void decorate(Json order, List<Json> products) {
    order['delivery'] = _publicDelivery(null, order['status'] as String);
    order['cancellation'] = null;
    for (final item in (order['items'] as List).cast<Json>()) {
      final p = products.where((p) => p['id'] == item['productId']).firstOrNull;
      final size = (p?['sizes'] as List?)?.cast<Json>().where((s) => s['code'] == item['size']).firstOrNull;
      item['sizeMl'] = size?['ml'] ?? const {'S': 150, 'M': 250, 'L': 350}[item['size']];
      item['imageUrl'] = p?['imageUrl'];
      item.putIfAbsent('customizationSummary', () => null);
    }
  }

  static Json _publicDelivery(_Closing? c, String status) => {
        'atDoorAt': c?.atDoorAt?.toIso8601String(),
        'doorSeen': c?.doorSeen ?? false,
        'customerConfirmed': c?.customerAt != null,
        'courierDelivered': c?.courierMark == 'delivered',
        'notice': status == 'at_door' && c?.courierMark == 'absent' ? 'absent_retry' : null,
      };

  void _sync(Json order) => order['delivery'] = _publicDelivery(_state[order['id']], order['status'] as String);

  /// Avanço de demonstração pelas cadeias novas (para em `at_door` / `picked_up`).
  Json advance(Json order) {
    final status = order['status'] as String;
    final chain = order['deliveryType'] == 'deliver' ? deliveryChain : pickUpChain;
    final i = chain.indexOf(status);
    if (i < 0 || i == chain.length - 1) return order;
    final next = chain[i + 1];
    order['status'] = next;
    final now = _db.now().toUtc();
    if (next == 'on_the_way') _db.map.outAt[order['id'] as String] = now.toIso8601String();
    if (next == 'at_door') _of(order['id'] as String).atDoorAt = now;
    final minutes = (order['estimatedMinutes'] as int) - 3;
    order['estimatedMinutes'] = next == 'at_door' || next == 'picked_up' ? 0 : (minutes < 1 ? 1 : minutes);
    _sync(order);
    _db.notifications.onStatus(order, status); // 020
    return order;
  }

  /// Prazos (também na leitura).
  bool tick(Json order, [DateTime? at]) {
    final now = at ?? _db.now().toUtc();
    final c = _state[order['id']];
    final status = order['status'] as String;
    if (c == null || (status != 'at_door' && status != 'delivered')) return false;
    bool after(DateTime? t, [int n = 1]) => t != null && now.isAfter(t.add(timeout * n));
    String? next;
    if (status == 'at_door' && c.customerAt == null && c.courierMark == null && after(c.atDoorAt)) {
      next = after(c.atDoorAt, 2) ? 'completed' : 'delivered';
    } else if (status == 'delivered') {
      if ((c.customerAt != null && c.courierMark == null && after(c.customerAt)) ||
          (c.courierMark == 'delivered' && c.customerAt == null && after(c.courierAt)) ||
          (c.customerAt == null && c.courierMark == null && after(c.atDoorAt, 2))) {
        next = 'completed';
      }
    }
    if (next == null) return false;
    order['status'] = next;
    _sync(order);
    _db.notifications.onStatus(order, status);
    return true;
  }

  int sweep(DateTime now) {
    var n = 0;
    for (final o in _db.allOrdersRaw) {
      if (tick(o, now)) n++;
    }
    return n;
  }

  /// "Recebi meu café".
  ApiResponse received(Json order) {
    final status = order['status'] as String;
    final c = _of(order['id'] as String);
    if (!const {'at_door', 'delivered', 'completed'}.contains(status)) return _invalid();
    if (c.customerAt == null && status != 'completed') {
      c.customerAt = _db.now().toUtc();
      if (c.courierMark == 'delivered') {
        order['status'] = 'completed';
      } else {
        order['status'] = 'delivered';
        _reviews[order['id'] as String] = false;
      }
    }
    _sync(order);
    _db.notifications.onStatus(order, status);
    return ApiResponse(200, order);
  }

  ApiResponse doorSeen(Json order) {
    _of(order['id'] as String).doorSeen = true;
    _sync(order);
    return const ApiResponse(204);
  }

  /// Marcação do entregador (demonstração).
  ApiResponse courier(Json order, Object? mark) {
    final status = order['status'] as String;
    final id = order['id'] as String;
    final c = _of(id);
    final now = _db.now().toUtc();
    switch (mark) {
      case 'delivered' || 'absent':
        if (!const {'on_the_way', 'at_door', 'delivered'}.contains(status)) return _invalid();
        c
          ..courierMark = mark as String
          ..courierAt = now;
        if (mark == 'delivered') {
          order['status'] = c.customerAt != null ? 'completed' : 'delivered';
        } else {
          order['status'] = c.customerAt != null ? 'delivered' : 'at_door';
          c.atDoorAt ??= now;
          _reviews[id] = false;
        }
        // 020: só o que o cliente vê; o "não encontrou você" só sem o "Recebi".
        _db.notifications.onStatus(order, status);
        if (mark == 'absent' && c.customerAt == null) _db.notifications.emit(order, 'courier_absent_retry');
      case 'refused':
        if (!const {'on_the_way', 'at_door'}.contains(status)) return _invalid();
        c
          ..courierMark = 'refused'
          ..courierAt = now;
        cancel(order, status, 'refused');
        _reviews[id] = false;
      default:
        return MockDatabase.validation([
          {'field': 'mark', 'rule': 'enum'},
        ]);
    }
    _sync(order);
    return ApiResponse(200, order);
  }

  /// Motivo da análise pela marcação e pelo "Recebi" (como o servidor, 016 R-closing).
  String reasonOf(String id) {
    final c = _state[id];
    if (c?.courierMark == 'refused') return 'refused';
    if (c?.courierMark == 'absent') return c?.customerAt != null ? 'divergence' : 'absent'; // 028 R6
    if (c?.customerAt != null && c?.courierMark == null) return 'awaiting_confirmation';
    return 'divergence';
  }

  /// 025: fila aberta, quando entrou e a decisão do ADM.
  Iterable<String> get openReviews => _reviews.entries.where((e) => !e.value).map((e) => e.key);
  bool? reviewState(String id) => _reviews[id];
  DateTime enteredAt(String id) => _state[id]?.courierAt ?? _state[id]?.customerAt ?? _db.now().toUtc();
  String? courierMarkOf(String id) => _state[id]?.courierMark;
  DateTime? customerAtOf(String id) => _state[id]?.customerAt;

  /// "Tentar de novo" do entregador (028): volta a sair para entrega; a revisão do ausente fecha.
  void retry(Json order) {
    final id = order['id'] as String;
    final c = _of(id);
    order['status'] = 'on_the_way';
    c
      ..courierMark = null
      ..courierAt = null
      ..atDoorAt = null;
    if (_reviews[id] == false) _reviews[id] = true;
    _sync(order);
  }

  void adminDecide(Json order, String decision) {
    final id = order['id'] as String;
    final status = order['status'] as String;
    final absent = reasonOf(id) == 'absent';
    switch (decision) {
      case 'wait_retry':
        // 028: nova tentativa; o prazo da porta só recomeça no próximo "Cheguei".
        if (status != 'completed' && status != 'cancelled') {
          order['status'] = 'on_the_way';
          _of(id)
            ..courierMark = null
            ..courierAt = null
            ..atDoorAt = null;
        }
      case 'cancel_refund':
        if (status != 'cancelled') cancel(order, status, 'absent');
      case 'refund_all' when absent:
        if (status != 'cancelled') cancel(order, status, 'absent', full: true);
      case 'confirm_delivery' || 'complete_now':
        if (status != 'completed' && status != 'cancelled') {
          order['status'] = 'completed';
          _db.notifications.onStatus(order, status);
        }
      case 'not_delivered':
        if (status != 'cancelled') cancel(order, status, 'absent', full: true);
      case 'refund_all':
        final refund = (order['cancellation'] as Json?)?['refund'] as Json?;
        if (refund != null) {
          refund
            ..['amount'] = (order['summary'] as Json)['total']
            ..['retainedDeliveryFee'] = 0.0
            ..['retainedCancellationFee'] = 0.0;
        }
    }
    _reviews[id] = true;
    _sync(order);
  }

  /// Decisão da análise (demonstração).
  ApiResponse review(Json order, Object? decision) {
    if (decision is! String || !const {'retry', 'cancel', 'cancel_full_refund', 'close'}.contains(decision)) {
      return MockDatabase.validation([
        {'field': 'decision', 'rule': 'enum'},
      ]);
    }
    final id = order['id'] as String;
    final status = order['status'] as String;
    if (_reviews[id] != false || status == 'cancelled' || status == 'completed') return _invalid();
    final c = _of(id);
    switch (decision) {
      case 'retry':
        order['status'] = 'on_the_way';
        c
          ..courierMark = null
          ..courierAt = null
          ..atDoorAt = null;
        _db.map.outAt[id] = _db.now().toUtc().toIso8601String();
      case 'cancel' || 'cancel_full_refund':
        cancel(order, status, 'absent', full: decision == 'cancel_full_refund');
      default:
        order['status'] = 'completed';
    }
    _reviews[id] = true;
    if (order['status'] != 'cancelled') _db.notifications.onStatus(order, status);
    _sync(order);
    return ApiResponse(200, order);
  }

  /// Cancela com o reembolso (`processing`) e devolve o cupom (016 A-1).
  void cancel(Json order, String stage, String reason, {bool full = false}) {
    final summary = order['summary'] as Json;
    final fee = ((summary['deliveryFee'] as num) * 100).round();
    final paidProducts = ((summary['total'] as num) * 100).round() - fee;
    final percent = (order['cancellationFeePercent'] as num?) ?? 10;
    final cancelFee = full || stage == 'placed' ? 0 : (paidProducts * percent / 100).round();
    final payment = order['payment'] as Json?;
    _db.monitoring.onCancelled(order, stage); // 027
    order['status'] = 'cancelled';
    order['cancellation'] = {
      'reason': reason,
      'cancelledAt': _db.now().toUtc().toIso8601String(),
      'refund': {
        'status': 'processing',
        'amount': (full ? paidProducts + fee : paidProducts - cancelFee) / 100,
        'retainedDeliveryFee': (full ? 0 : fee) / 100,
        'retainedCancellationFee': cancelFee / 100,
        'method': payment?['method'] ?? order['paymentMethod'],
        'cardLast4': payment?['cardLast4'],
      },
    };
    _db.coupons.restore(order['id'] as String);
    _db.documents.cancel(order); // 018 FR-011
    _db.notifications.emit(order, reason == 'customer' ? 'order_cancelled' : 'delivery_cancelled'); // 020
  }

  // ---------------------------------------------------------------- 017: cancelar e reembolso

  static const allowedStages = {'placed', 'preparing', 'awaiting_courier'};

  /// Espera do banco simulado antes do `available` (como o `PAYMENT_DELAY_MS`).
  Duration settleDelay = const Duration(seconds: 1);

  ({int paid, int fee, num percent}) _values(Json order) {
    final summary = order['summary'] as Json;
    final fee = ((summary['deliveryFee'] as num) * 100).round();
    return (
      paid: ((summary['total'] as num) * 100).round() - fee,
      fee: fee,
      percent: (order['cancellationFeePercent'] as num?) ?? 10,
    );
  }

  ApiResponse quote(Json order) {
    final status = order['status'] as String;
    final v = _values(order);
    final cancelFee = status == 'placed' ? 0 : (v.paid * v.percent / 100).round();
    return ApiResponse(200, {
      'allowed': allowedStages.contains(status),
      'reason': switch (status) {
        _ when allowedStages.contains(status) => null,
        'cancelled' => 'already_cancelled',
        'awaiting_payment' || 'not_paid' => 'not_paid',
        _ => 'already_out',
      },
      'refundAmount': (v.paid - cancelFee) / 100,
      'retainedDeliveryFee': v.fee / 100,
      'retainedCancellationFee': cancelFee / 100,
      'feePercent': v.percent,
    });
  }

  ApiResponse cancelByCustomer(Json order) {
    final status = order['status'] as String;
    final reason = (order['cancellation'] as Json?)?['reason'];
    if (status == 'cancelled' && reason == 'customer') return ApiResponse(200, order);
    if (!allowedStages.contains(status)) {
      return const ApiResponse(409, {
        'error': {'code': 'cancel_not_allowed', 'message': 'Seu pedido já saiu para entrega e não pode mais ser cancelado.'},
      });
    }
    cancel(order, status, 'customer');
    return ApiResponse(200, order);
  }

  void _available(Json order, Json r) {
    r['status'] = 'available';
    _db.notifications.emit(order, 'refund_available', amount: r['amount'] as num); // 020
  }

  Json? _refund(Json order) => (order['cancellation'] as Json?)?['refund'] as Json?;

  /// `processing → available` depois da espera (na leitura, como os prazos).
  void settleIfDue(Json order) {
    final r = _refund(order);
    if (r == null || r['status'] != 'processing') return;
    final at = DateTime.parse((order['cancellation'] as Json)['cancelledAt'] as String);
    if (!_db.now().toUtc().isBefore(at.add(settleDelay))) _available(order, r);
  }

  ApiResponse settle(Json order) {
    final r = _refund(order);
    if (r != null && r['status'] == 'processing') _available(order, r);
    return ApiResponse(200, order);
  }

  ApiResponse refund(Json order, String? key) {
    if (key == null || key.isEmpty) {
      return MockDatabase.validation([
        {'field': 'Idempotency-Key', 'rule': 'required'},
      ]);
    }
    final r = _refund(order);
    final status = r?['status'];
    if (status == 'requested' || status == 'refunded') return ApiResponse(200, order);
    if (status != 'available' && status != 'failed') {
      return const ApiResponse(409, {
        'error': {'code': 'refund_not_available', 'message': 'O reembolso ainda não está disponível. Aguarde um instante.'},
      });
    }
    r!['status'] = 'refunded';
    _db.monitoring.onRefunded(order); // 027
    _db.notifications.emit(order, 'refund_completed', amount: r['amount'] as num); // 020
    return ApiResponse(200, order);
  }

  static ApiResponse _invalid() => const ApiResponse(409, {
        'error': {'code': 'invalid_order_state', 'message': 'Esta ação não vale para o pedido agora. Atualize a tela.'},
      });
}

class _Closing {
  DateTime? atDoorAt;
  DateTime? customerAt;
  String? courierMark;
  DateTime? courierAt;
  bool doorSeen = false;
}
