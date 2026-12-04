import '../models/models.dart';
import 'api_client.dart';
import 'mock_catalog.dart';
import 'mock_database.dart';

/// 021-B (contrato 1.5.0): baixar meus dados e excluir a conta, com as regras do servidor
/// (`server/lib/src/privacy/privacy_routes.dart`).
class MockPrivacy {
  MockPrivacy(this._db);
  final MockDatabase _db;

  final _exports = <String, DateTime>{};
  void reset() => _exports.clear();

  static const _deletes = [
    'perfil, foto e nome de usuário',
    'endereço',
    'cartões salvos',
    'favoritos',
    'notificações',
    'cupons da conta',
    'sessões e aparelhos lembrados',
  ];
  static const _keeps = ['pedidos e notas fiscais, sem o seu nome', 'avaliações, como "Cliente"'];
  static const _done = {'delivered', 'completed', 'picked_up', 'cancelled', 'not_paid'};

  Json _user(String userId) => _db.users.firstWhere((u) => u['id'] == userId);

  ApiResponse export(String userId, Json body) {
    final user = _user(userId);
    if (user['passwordHash'] == null) {
      final grant = body['grant'];
      if (grant is! String || grant.trim().isEmpty || grant.length > 200) return _validation('grant');
    } else {
      final bad = _db.accounts.checkPassword(userId, body['password'], 'password');
      if (bad != null) return bad;
    }
    final now = DateTime.now().toUtc();
    final last = _exports[userId];
    if (last != null && now.difference(last) < const Duration(hours: 1)) {
      return _error(429, 'export_too_soon', 'Você já baixou seus dados há pouco. Tente de novo em alguns minutos.');
    }
    _exports[userId] = now;
    final address = user['address'] as Json?;
    final orders = [for (final o in _db.allOrdersRaw) if (o['userId'] == userId) o];
    return ApiResponse(200, safeForSpreadsheets({
      'geradoEm': now.toIso8601String(),
      'perfil': {
        'id': user['id'],
        'nome': user['name'],
        'usuario': user['username'],
        'email': user['email'],
        'provedor': user['provider'],
        'clienteDesde': user['memberSince'],
        'temFoto': user['avatarUrl'] != null,
      },
      'endereco': address == null
          ? null
          : {for (final e in address.entries) if (e.key != 'point') e.key: e.value},
      'cartoes': [
        for (final c in _db.cart.cardsOf(userId))
          {'bandeira': c['brand'], 'ultimos4': c['last4'], 'nome': c['holderName'], 'mesValidade': c['expiryMonth'], 'anoValidade': c['expiryYear']},
      ],
      'pedidos': [
        for (final o in orders)
          {
            'id': o['id'],
            'status': o['status'],
            'pagamento': o['paymentMethod'],
            'total': (o['summary'] as Json?)?['total'],
            'feitoEm': o['createdAt'],
            'itens': [
              for (final i in (o['items'] as List? ?? const []).cast<Json>())
                {'cafe': i['name'], 'tamanho': i['size'], 'quantidade': i['quantity']},
            ],
          },
      ],
      'pagamentos': [
        for (final o in orders)
          if (o['payment'] case final Json p)
            {'pedido': o['id'], 'forma': p['method'], 'status': p['status'], 'bandeira': p['cardBrand'], 'ultimos4': p['cardLast4']},
      ],
      'avaliacoes': [
        for (final r in _db.catalog.reviews)
          if (r['userId'] == userId) {'cafe': r['productId'], 'nota': r['rating'], 'comentario': r['comment'], 'feitaEm': r['createdAt']},
      ],
      'favoritos': [for (final id in _db.catalog.favoriteIdsOf(userId)) {'cafe': id}],
      'notificacoes': [
        for (final n in _db.notifications.allOf(userId))
          {'titulo': n['title'], 'texto': n['body'], 'criadaEm': n['createdAt'], 'lidaEm': n['readAt']},
      ],
      'cupons': [
        for (final w in _db.coupons.walletOf(userId)) {'cupom': w['couponId'], 'status': w['status'], 'usos': w['uses']},
      ],
      'aceites': [
        for (final a in _db.accounts.acceptances)
          if (a['userId'] == userId) {'versaoTermos': a['termsVersion'], 'versaoPolitica': a['privacyVersion']},
      ],
    }) as Json);
  }

  ({bool inProgress, num refund}) _state(String userId) {
    var inProgress = false;
    num refund = 0;
    for (final o in _db.allOrdersRaw.where((o) => o['userId'] == userId)) {
      if (!_done.contains(o['status'])) inProgress = true;
      final r = (o['cancellation'] as Json?)?['refund'] as Json?;
      if (r != null && r['status'] == 'available') refund += r['amount'] as num;
    }
    return (inProgress: inProgress, refund: refund);
  }

  ApiResponse preview(String userId) {
    final s = _state(userId);
    return ApiResponse(200, {
      'deletes': _deletes,
      'keeps': _keeps,
      'orderInProgress': s.inProgress,
      'refundAvailable': s.refund == 0 ? null : s.refund,
      'confirmWith': _user(userId)['passwordHash'] == null ? 'word' : 'password',
    });
  }

  ApiResponse delete(String userId, Json body) {
    final accept = body['acceptRefundLoss'];
    if (accept != null && accept is! bool) return _validation('acceptRefundLoss');
    final user = _user(userId);
    if (user['passwordHash'] == null) {
      final word = body['word'];
      if (word is! String || word.trim() != 'EXCLUIR') return _validation('word');
    } else {
      final bad = _db.accounts.checkPassword(userId, body['password'], 'password');
      if (bad != null) return bad;
    }
    final s = _state(userId);
    if (s.inProgress) {
      return _error(409, 'order_in_progress',
          'Você tem um pedido em andamento. Espere a entrega ou cancele o pedido antes de excluir a conta.');
    }
    if (s.refund > 0 && accept != true) {
      return _error(409, 'refund_not_accepted', 'Você tem um reembolso disponível. Solicite o reembolso ou confirme que abre mão dele.');
    }
    if (user['role'] == UserRole.adm.apiValue && _db.users.where((u) => u['role'] == UserRole.adm.apiValue).length <= 1) {
      return _error(409, 'last_admin', 'Esta é a única conta de administrador. Crie outra antes de excluir.');
    }
    for (final o in _db.allOrdersRaw.where((o) => o['userId'] == userId)) {
      o['userId'] = null; // o pedido e a nota ficam, sem o dono
    }
    _db.catalog.forgetUser(userId);
    _db.chat.forgetUser(userId); // 029: "Cliente removido"
    _db.catalog.forgetFavorites(userId);
    _db.cart.forgetUser(userId);
    _db.coupons.forgetUser(userId);
    _db.notifications.forgetUser(userId);
    _db.accounts.forgetUser(userId);
    _db.accounts.acceptances.removeWhere((a) => a['userId'] == userId);
    _db.revokeAllSessions(userId);
    _exports.remove(userId);
    _db.users.removeWhere((u) => u['id'] == userId);
    return const ApiResponse(204);
  }

  static ApiResponse _validation(String field) => _error(400, 'validation_error', 'Dados inválidos.', {
        'fields': [
          {'field': field, 'rule': 'invalid'},
        ],
      });

  static ApiResponse _error(int status, String code, String message, [Json? details]) => ApiResponse(status, {
        'error': {'code': code, 'message': message, if (details != null) 'details': details},
      });
}

/// Texto que começa com `=`, `+` ou `@` ganha um apóstrofo (planilhas não executam como fórmula).
Object? safeForSpreadsheets(Object? value) => switch (value) {
      String s when s.isNotEmpty && '=+@'.contains(s[0]) => "'$s",
      Map m => <String, Object?>{for (final e in m.entries) e.key as String: safeForSpreadsheets(e.value)},
      List l => [for (final v in l) safeForSpreadsheets(v)],
      _ => value,
    };
