import '../models/models.dart';
import 'api_client.dart';
import 'mock_database.dart';

/// Pessoas e moderação no simulador (026, e a análise da 030 T007), com as mesmas regras do
/// servidor (`server/lib/src/admin/user_admin_routes.dart`, `courier_admin_routes.dart` e
/// `rating_admin_routes.dart`). Toda escrita vai ao registro (024).
class MockAdminPeople {
  MockAdminPeople(this._db);
  final MockDatabase _db;

  static const pageSize = 20;
  static const statuses = {'active', 'suspended', 'under_review', 'locked'};
  static const roles = {'cliente', 'adm', 'entregador'};
  static const _closed = {'delivered', 'completed', 'picked_up', 'cancelled', 'not_paid'};
  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  static ApiResponse _error(int status, String code, String message, [Json? details]) =>
      ApiResponse(status, {'error': {'code': code, 'message': message, if (details != null) 'details': details}});
  static Map<String, String> _f(String field, String rule) => {'field': field, 'rule': rule};
  static ApiResponse _notFound() => _error(404, 'user_not_found', 'Conta não encontrada.');
  static String _clean(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');

  static List<Map<String, String>> _text(Object? v, String name, int max) {
    if (v is! String || _clean(v).isEmpty) return [_f(name, 'required')];
    if (_control.hasMatch(v)) return [_f(name, 'control')];
    return _clean(v).runes.length > max ? [_f(name, 'length')] : const [];
  }

  Json? _user(String id) => _db.users.where((u) => u['id'] == id).firstOrNull;
  bool _locked(Json u) => _db.isLocked('user:${u['id']}');
  String _status(Json u) => (u['status'] as String?) ?? 'active';
  String _role(Json u) => (u['role'] as String?) ?? 'cliente';

  bool _inProgress(String id) =>
      _db.allOrdersRaw.any((o) => o['userId'] == id && !_closed.contains(o['status']));

  ApiResponse? _reauth(String adminId, String? password) {
    final admin = _user(adminId);
    if (password == null || password.isEmpty || admin == null || MockDatabase.testHash(password) != admin['passwordHash']) {
      return _error(403, 'reauth_required', 'Confirme sua senha para concluir esta ação.');
    }
    return null;
  }

  // ----------------------------------------------------------------- lista e ficha

  ApiResponse list(Map<String, String> query, {String? onlyRole}) {
    final raw = (query['q'] ?? '').trim();
    final status = query['status'];
    final role = onlyRole ?? query['role'];
    final offset = int.tryParse(query['cursor'] ?? '0') ?? -1;
    final problems = [
      if (raw.length > 80) _f('q', 'length'),
      if (status != null && !statuses.contains(status)) _f('status', 'enum'),
      if (role != null && !roles.contains(role)) _f('role', 'enum'),
      if (offset < 0) _f('cursor', 'format'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final q = raw.toLowerCase();
    final found = _db.users.where((u) {
      if (q.isNotEmpty &&
          !['name', 'username', 'email'].any((k) => ((u[k] as String?) ?? '').toLowerCase().contains(q))) {
        return false;
      }
      if (role != null && _role(u) != role) return false;
      if (status == 'locked') return _locked(u);
      return status == null || _status(u) == status;
    }).toList()
      ..sort((a, b) {
        final byName = (a['name'] as String).toLowerCase().compareTo((b['name'] as String).toLowerCase());
        return byName != 0 ? byName : (a['id'] as String).compareTo(b['id'] as String);
      });
    final page = found.skip(offset).take(pageSize);
    return ApiResponse(200, {
      'items': [
        for (final u in page)
          {
            'id': u['id'],
            'name': u['name'],
            'username': u['username'],
            'email': u['email'],
            'role': _role(u),
            'status': _status(u),
            'locked': _locked(u),
          },
      ],
      'nextCursor': found.length > offset + pageSize ? '${offset + pageSize}' : null,
    });
  }

  /// Ficha mínima (FR-002).
  Json detail(Json u) {
    final id = u['id'] as String;
    String? by(Object? adminId) => adminId == null ? null : _user(adminId as String)?['username'] as String?;
    return {
      'id': id,
      'name': u['name'],
      'username': u['username'],
      'email': u['email'],
      'provider': u['provider'] ?? 'password',
      'createdAt': u['memberSince'] ?? DateTime.utc(2026, 1, 1).toIso8601String(),
      'lastLoginAt': u['lastLoginAt'],
      'status': _status(u),
      'statusReason': u['statusReason'],
      'statusBy': by(u['statusBy']),
      'statusAt': u['statusAt'],
      'reviewNote': u['reviewNote'],
      'role': _role(u),
      'orders': _db.allOrdersRaw.where((o) => o['userId'] == id).length,
      'hasPassword': u['passwordHash'] != null,
      'locked': _locked(u),
      'history': [
        for (final a in _db.admin.audit.reversed.where((a) => a['targetType'] == 'user' && a['targetId'] == id).take(20))
          {'action': a['action'], 'adminUsername': a['adminUsername'], 'createdAt': a['createdAt']},
      ],
    };
  }

  ApiResponse get(String id) {
    final u = _user(id);
    return u == null ? _notFound() : ApiResponse(200, detail(u));
  }

  // ----------------------------------------------------------------- suporte

  ApiResponse passwordReset(String adminId, String id) {
    final u = _user(id);
    if (u == null) return _notFound();
    if (u['passwordHash'] == null && _role(u) == 'cliente') {
      return _error(409, 'no_password', 'Esta conta entra pelo Google ou pela Apple e não tem senha.');
    }
    _db.accounts.forgot({'identifier': u['email']});
    _db.admin.record(adminId, 'user.password_reset', 'user', targetId: id);
    return const ApiResponse(202);
  }

  ApiResponse unlock(String adminId, String id) {
    if (_user(id) == null) return _notFound();
    _db.unlock('user:$id');
    _db.admin.record(adminId, 'user.unlock', 'user', targetId: id);
    return const ApiResponse(204);
  }

  ApiResponse _changeStatus(String adminId, String id, String? password,
      {required String action, required String status, String? reason, String? note, required ApiResponse? Function(Json u) check}) {
    final u = _user(id);
    if (u == null) return _notFound();
    if (_reauth(adminId, password) case final denied?) return denied;
    if (check(u) case final refused?) return refused;
    final before = {'status': _status(u), 'statusReason': u['statusReason']};
    u
      ..['status'] = status
      ..['statusReason'] = reason
      ..['statusBy'] = adminId
      ..['statusAt'] = _db.now().toUtc().toIso8601String();
    if (status == 'under_review') u['reviewNote'] = note;
    if (status != 'active') _db.accounts.endSessions(id);
    _db.admin.record(adminId, action, 'user',
        targetId: id, before: before, after: {'status': status, 'statusReason': reason});
    return ApiResponse(200, detail(u));
  }

  ApiResponse suspend(String adminId, String id, Json body, String? password) {
    final problems = _text(body['reason'], 'reason', 250);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    return _changeStatus(adminId, id, password, action: 'user.suspend', status: 'suspended', reason: _clean(body['reason'] as String),
        check: (u) {
      if (_role(u) == 'adm') return _error(409, 'target_is_admin', 'Contas de administrador não podem ser suspensas.');
      if (_inProgress(id)) return _error(409, 'order_in_progress', 'A conta tem um pedido em andamento. Espere o pedido terminar.');
      return null;
    });
  }

  ApiResponse reactivate(String adminId, String id, String? password) => _changeStatus(adminId, id, password,
      action: 'user.reactivate',
      status: 'active',
      check: (u) => _status(u) == 'suspended' ? null : _error(409, 'not_suspended', 'Esta conta não está suspensa.'));

  ApiResponse startReview(String adminId, String id, Json body, String? password) {
    final note = body['note'];
    if (note != null && note is! String) return MockDatabase.validation([_f('note', 'format')]);
    final clean = note is String && note.trim().isNotEmpty ? _clean(note) : null;
    if (clean != null && (clean.runes.length > 500 || _control.hasMatch(note as String))) {
      return MockDatabase.validation([_f('note', 'length')]);
    }
    return _changeStatus(adminId, id, password, action: 'user.review', status: 'under_review', note: clean, check: (u) {
      if (_role(u) == 'adm') return _error(409, 'target_is_admin', 'Contas de administrador não entram em análise.');
      if (_status(u) == 'suspended') return _error(409, 'account_suspended', 'Reative a conta antes de colocá-la em análise.');
      return null;
    });
  }

  ApiResponse endReview(String adminId, String id, String? password) => _changeStatus(adminId, id, password,
      action: 'user.review_end',
      status: 'active',
      check: (u) => _status(u) == 'under_review' ? null : _error(409, 'not_under_review', 'Esta conta não está em análise.'));

  ApiResponse setRole(String adminId, String id, Json body, String? password) {
    final u = _user(id);
    if (u == null) return _notFound();
    final role = body['role'];
    if (role is! String || !roles.contains(role)) return MockDatabase.validation([_f('role', 'enum')]);
    if (_reauth(adminId, password) case final denied?) return denied;
    final before = _role(u);
    if (before == role) return ApiResponse(200, {...detail(u), 'codeSent': false});
    if (before == 'adm' && _db.users.where((x) => _role(x) == 'adm' && _status(x) == 'active').length <= 1) {
      return _error(409, 'last_admin', 'É preciso manter ao menos uma conta de administrador ativa.');
    }
    if (role != 'cliente' && _inProgress(id)) {
      return _error(409, 'order_in_progress', 'A conta tem um pedido em andamento. Espere o pedido terminar.');
    }
    u['role'] = role;
    _db.accounts.endSessions(id);
    _db.admin.record(adminId, 'user.role', 'user', targetId: id, before: {'role': before}, after: {'role': role});
    final codeSent = role != 'cliente' && u['passwordHash'] == null;
    if (codeSent) _db.accounts.forgot({'identifier': u['email']});
    return ApiResponse(200, {...detail(u), 'codeSent': codeSent});
  }

  // ----------------------------------------------------------------- entregadores

  ApiResponse courier(String id) {
    final u = _user(id);
    if (u == null || _role(u) != 'entregador') return _notFound();
    return ApiResponse(200, {...detail(u), 'counters': const {'inProgress': 0, 'deliveredToday': 0, 'absent30d': 0}});
  }

  // ----------------------------------------------------------------- avaliações

  Json? _rating(String id) => _db.catalog.reviews.where((r) => r['id'] == id).firstOrNull;

  Json _ratingJson(Json r) => {
        'id': r['id'],
        'kind': 'product',
        'productId': r['productId'],
        'productName': _db.findProduct(r['productId'] as String)?['name'] ?? '',
        'authorName': r['userId'] == null ? 'Cliente' : (_user(r['userId'] as String)?['name'] ?? 'Cliente'),
        'rating': r['rating'],
        'comment': r['comment'],
        'createdAt': r['createdAt'],
        'blocked': r['status'] == 'hidden',
        'featured': r['featured'] == true,
        'blockReason': r['blockReason'],
      };

  ApiResponse ratings(Map<String, String> query) {
    final kind = query['kind'] ?? 'product';
    final rating = query['rating'] == null ? null : int.tryParse(query['rating']!);
    final offset = int.tryParse(query['cursor'] ?? '0') ?? -1;
    bool? flag(String k) => switch (query[k]) { 'true' => true, 'false' => false, _ => null };
    final problems = [
      if (!const {'product', 'order'}.contains(kind)) _f('kind', 'enum'),
      if (query['rating'] != null && (rating == null || rating < 1 || rating > 5)) _f('rating', 'range'),
      for (final k in const ['withComment', 'blocked', 'featured'])
        if (query[k] != null && flag(k) == null) _f(k, 'format'),
      if (offset < 0) _f('cursor', 'format'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    if (kind == 'order') {
      final all = _db.ratings.orderRatingsList
          .where((r) => rating == null || r['rating'] == rating)
          .where((r) => flag('withComment') == null || (r['comment'] != null) == flag('withComment'))
          .toList();
      return ApiResponse(200, {
        'items': [
          for (final r in all.skip(offset).take(pageSize))
            {
              'id': r['orderId'],
              'kind': 'order',
              'orderId': r['orderId'],
              'authorName': _user(r['userId'] as String? ?? '')?['name'] ?? 'Cliente',
              'rating': r['rating'],
              'comment': r['comment'],
              'createdAt': r['createdAt'],
              'blocked': false,
              'featured': false,
            },
        ],
        'nextCursor': all.length > offset + pageSize ? '${offset + pageSize}' : null,
      });
    }
    final all = _db.catalog.reviews.where((r) {
      if (query['productId'] != null && r['productId'] != query['productId']) return false;
      if (rating != null && r['rating'] != rating) return false;
      if (flag('withComment') != null && (r['comment'] != null) != flag('withComment')) return false;
      if (flag('blocked') != null && (r['status'] == 'hidden') != flag('blocked')) return false;
      if (flag('featured') != null && (r['featured'] == true) != flag('featured')) return false;
      return true;
    }).toList()
      ..sort((a, b) => (b['createdAt'] as String).compareTo(a['createdAt'] as String));
    return ApiResponse(200, {
      'items': [for (final r in all.skip(offset).take(pageSize)) _ratingJson(r)],
      'nextCursor': all.length > offset + pageSize ? '${offset + pageSize}' : null,
    });
  }

  ApiResponse _moderate(String adminId, String id, String action, ApiResponse? Function(Json r) apply) {
    final r = _rating(id);
    if (r == null) return _error(404, 'rating_not_found', 'Avaliação não encontrada.');
    final before = _ratingJson(r);
    if (apply(r) case final refused?) return refused;
    r
      ..['moderatedBy'] = adminId
      ..['moderatedAt'] = _db.now().toUtc().toIso8601String();
    final after = _ratingJson(r);
    _db.admin.record(adminId, action, 'rating', targetId: id, before: before, after: after);
    return ApiResponse(200, after);
  }

  ApiResponse block(String adminId, String id, Json body) {
    final problems = _text(body['reason'], 'reason', 250);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    return _moderate(adminId, id, 'rating.block', (r) {
      r
        ..['status'] = 'hidden'
        ..['featured'] = false
        ..['blockReason'] = _clean(body['reason'] as String);
      return null;
    });
  }

  ApiResponse unblock(String adminId, String id) => _moderate(adminId, id, 'rating.unblock', (r) {
        if (r['status'] != 'hidden') return _error(409, 'rating_not_blocked', 'Esta avaliação não está bloqueada.');
        r
          ..['status'] = 'visible'
          ..['blockReason'] = null;
        return null;
      });

  ApiResponse feature(String adminId, String id) => _moderate(adminId, id, 'rating.feature', (r) {
        if (r['status'] == 'hidden') return _error(409, 'rating_blocked', 'Desbloqueie a avaliação antes de destacá-la.');
        for (final other in _db.catalog.reviews.where((x) => x['productId'] == r['productId'])) {
          other['featured'] = false;
        }
        r['featured'] = true;
        return null;
      });

  ApiResponse delete(String adminId, String id) {
    final r = _rating(id);
    if (r != null) {
      _db.catalog.reviews.remove(r);
      _db.admin.record(adminId, 'rating.delete', 'rating', targetId: id, before: _ratingJson(r));
      return const ApiResponse(204);
    }
    final order = _db.ratings.removeOrderRating(id);
    if (order == null) return _error(404, 'rating_not_found', 'Avaliação não encontrada.');
    _db.admin.record(adminId, 'rating.delete', 'rating',
        targetId: id, before: {'kind': 'order', 'rating': order['rating'], 'comment': order['comment']});
    return const ApiResponse(204);
  }
}
