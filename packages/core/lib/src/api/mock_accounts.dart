import 'dart:convert';
import 'dart:math';

import '../models/models.dart';
import 'api_client.dart';
import 'mock_account_validation.dart';
import 'mock_database.dart';
import 'mock_map.dart';

/// Rotas da onda 2 no simulador (só testes): contas (005), termos (021-A) e endereço (014-A).
///
/// Mesmo comportamento do servidor (`server/lib/src/auth`, `legal`, `address`), em memória.
/// Diferenças: hash de teste em vez de bcrypt; um IP só (`local`); CEP pela base simulada.
class MockAccounts {
  MockAccounts(this._db);
  final MockDatabase _db;
  final _random = Random.secure();

  static const rememberTtl = Duration(days: 30);
  static const codeTtl = Duration(minutes: 15);
  static const cookieName = 'cs_remember';

  // Estado (zerado no reset do banco).
  final _remembered = <String, _Remembered>{}; // hash atual → aparelho
  final _resets = <String, _Reset>{}; // userId → código vigente
  final _lastResetRequest = <String, DateTime>{};
  final inbox = <Json>[];
  final legalDocs = <Json>[];
  final acceptances = <Json>[];
  final addresses = <String, Json>{};
  final avatars = <String, ({String type, List<int> bytes, String userId})>{};
  final _ipHits = <String, ({int count, DateTime start, DateTime? lockedUntil})>{};
  final _cepCache = <String, ({Json? result, DateTime expires})>{};
  final externalIdentities = <String, String>{}; // provider|subject → userId

  /// Simula o serviço de CEP fora do ar (plano B).
  bool cepOffline = false;

  void reset() {
    _remembered.clear();
    _resets.clear();
    _passwordFailures.clear();
    _lastResetRequest.clear();
    inbox.clear();
    acceptances.clear();
    addresses.clear();
    avatars.clear();
    _ipHits.clear();
    _cepCache.clear();
    cepOffline = false;
    externalIdentities
      ..clear()
      ..addAll({'google|demo-google-bia': 'u_bia', 'apple|demo-apple-caio': 'u_caio'});
    legalDocs
      ..clear()
      ..addAll([
        for (final t in const [
          ('terms', 'Termos de Uso', 'Termos de Uso do Coffee Shop (projeto de estudo).'),
          ('privacy', 'Política de Privacidade',
              'Política de Privacidade do Coffee Shop (projeto de estudo). Baixar meus dados e Excluir conta ficam no Perfil.'),
          ('credits', 'Créditos', 'Projeto da disciplina Mobile II, prof. Malfate. Design original no Figma.'),
          ('cancellation', 'Políticas de cancelamento e reembolso',
              'Demonstração. Antes do preparo volta 100% dos produtos; depois, ficam retidos {{taxa}}% (taxa de cancelamento). A taxa de entrega não volta.'),
        ])
          {
            'type': t.$1,
            'version': t.$1 == 'privacy' ? '3.0' : '1.0', // Política 3.0 (028 E-1)
            'title': t.$2,
            'body': t.$3,
            'effectiveAt': '2026-12-02T00:00:00.000Z',
            'changesSummary':
                t.$1 == 'privacy' ? 'Agora você pode baixar os seus dados e excluir a sua conta pelo perfil.' : null,
          },
      ]);
    for (final u in const ['u_1', 'u_bia', 'u_caio', 'u_davi', 'u_admin', 'u_cliente_analise', 'u_cliente_bloqueado', 'u_entregador']) {
      acceptances.add({'userId': u, 'termsVersion': '1.0', 'privacyVersion': '3.0'});
    }
    for (final a in mockSeedAddresses.entries) {
      addresses[a.key] = Map.of(a.value);
    }
  }

  DateTime get _now => _db.now().toUtc();

  String _randomToken([int bytes = 32]) =>
      base64Url.encode(List<int>.generate(bytes, (_) => _random.nextInt(256))).replaceAll('=', '');

  static String _hash(String token) {
    var h = 0xcbf29ce4;
    for (final unit in utf8.encode(token)) {
      h ^= unit;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return '${h.toRadixString(16)}:${token.length}:${token.hashCode}';
  }

  // ---------------------------------------------------------------- usuário

  /// Campos da onda 2 do usuário (`provider`, `emailConfirmed`, `termsAccepted`, endereço).
  Json userExtras(String userId) {
    final u = _db.users.firstWhere((u) => u['id'] == userId);
    final address = addresses[userId];
    return {
      'provider': u['provider'] ?? 'password',
      'emailConfirmed': u['emailConfirmed'] ?? true,
      'hasPassword': u['passwordHash'] != null, // 1.5.0 (010)
      'termsAccepted': hasAccepted(userId),
      'hasAddress': address != null,
      'deliveryAddress': address == null ? null : _deliveryJson(address),
    };
  }

  Json _deliveryJson(Json a) => {
        ...a,
        'city': 'Palmas',
        'state': 'TO',
        'pointStatus': a['point'] == null ? 'pending' : 'confirmed',
        'point': a['point'],
        'formatted': formatAddress(a['block'] as String, a['street'] as String, a['lot'] as String, a['district'] as String),
      };

  static String formatAddress(String block, String street, String lot, String district) {
    final line = '$block, $street, Lote $lot, $district, Palmas-TO';
    return line.length <= 160 ? line : '${line.substring(0, 157)}...';
  }

  Json? _findUser(String identifier) {
    final byEmail = identifier.contains('@');
    for (final u in _db.users) {
      if (byEmail ? u['email'] == identifier : (u['username'] as String).toLowerCase() == identifier) return u;
    }
    return null;
  }

  // ------------------------------------------------------------------ termos

  ({String terms, String privacy}) currentVersions() {
    String latest(String type) =>
        legalDocs.where((d) => d['type'] == type).map((d) => d['version'] as String).reduce((a, b) => _cmp(a, b) >= 0 ? a : b);
    return (terms: latest('terms'), privacy: latest('privacy'));
  }

  static int _cmp(String a, String b) {
    final x = a.split('.').map(int.parse).toList();
    final y = b.split('.').map(int.parse).toList();
    return x[0] != y[0] ? x[0] - y[0] : x[1] - y[1];
  }

  bool hasAccepted(String userId) {
    final v = currentVersions();
    return acceptances.any((a) => a['userId'] == userId && a['termsVersion'] == v.terms && a['privacyVersion'] == v.privacy);
  }

  Json _currentDetails() {
    final v = currentVersions();
    return {'termsVersion': v.terms, 'privacyVersion': v.privacy};
  }

  /// Barreira do aceite (021-A R2) para as rotas autenticadas.
  ApiResponse? termsGate(String userId, HttpMethod method, List<String> segments) {
    final free = (method == HttpMethod.get && _eq(segments, ['me'])) ||
        (method == HttpMethod.post && _eq(segments, ['me', 'legal-acceptance'])) ||
        (method == HttpMethod.post && _eq(segments, ['auth', 'logout']));
    if (free || hasAccepted(userId)) return null;
    return _error(403, 'terms_acceptance_required', 'Atualizamos nossos termos. Aceite para continuar.', _currentDetails());
  }

  static bool _eq(List<String> a, List<String> b) => a.length == b.length && List.generate(a.length, (i) => a[i] == b[i]).every((x) => x);

  // ------------------------------------------------------------ limites por IP

  static const _scopes = <String, ({int max, Duration window})>{
    'login': (max: 20, window: Duration(minutes: 15)),
    'recovery': (max: 10, window: Duration(minutes: 15)),
    'register': (max: 10, window: Duration(hours: 1)),
    'cep': (max: 30, window: Duration(minutes: 1)),
  };

  int? _ipLocked(String key) {
    final h = _ipHits[key];
    final until = h?.lockedUntil;
    if (until == null) return null;
    final left = until.difference(_now);
    if (left <= Duration.zero) {
      _ipHits.remove(key);
      return null;
    }
    return (left.inMilliseconds / 1000).ceil();
  }

  bool _ipHit(String key, String scope) {
    final rule = _scopes[scope]!;
    final h = _ipHits[key];
    if (h == null || !h.start.isAfter(_now.subtract(rule.window))) {
      _ipHits[key] = (count: 1, start: _now, lockedUntil: null);
      return false;
    }
    final count = h.count + 1;
    final over = count > rule.max;
    _ipHits[key] = (count: count, start: h.start, lockedUntil: over ? _now.add(rule.window) : h.lockedUntil);
    return over;
  }

  ApiResponse? _ipGate(String scope, {String who = 'local', bool count = true}) {
    final key = '$who|$scope';
    final locked = _ipLocked(key);
    if (locked != null) return tooMany(locked);
    if (count && _ipHit(key, scope)) return tooMany(_scopes[scope]!.window.inSeconds);
    return null;
  }

  static String lockedMessage(int seconds) {
    final minutes = (seconds / 60).ceil().clamp(1, 1440);
    return 'Muitas tentativas. Tente novamente em $minutes ${minutes == 1 ? 'minuto' : 'minutos'}.';
  }

  static ApiResponse tooMany(int s) =>
      _error(429, 'too_many_attempts', lockedMessage(s), {'retryAfterSeconds': s});
  static ApiResponse accountLocked(int s) =>
      _error(429, 'account_locked', lockedMessage(s), {'retryAfterSeconds': s});

  // ------------------------------------------------------------------- login

  ApiResponse login(Json body) {
    final problems = MockAccountValidation.login(body);
    if (problems.isNotEmpty) return _validation(problems);
    final raw = (body['identifier'] ?? body['email']) as String;
    final identifier = MockAccountValidation.normalizeIdentifier(raw);
    final ipLocked = _ipLocked('local|login');
    if (ipLocked != null) return tooMany(ipLocked);
    final user = _findUser(identifier);
    final key = user == null ? 'id:$identifier' : 'user:${user['id']}';
    final locked = _db.lockedFor(key);
    if (locked != null) return accountLocked(locked);
    final hash = MockDatabase.testHash(body['password'] as String);
    if (user == null || user['passwordHash'] == null || user['passwordHash'] != hash) {
      final ipBlocked = _ipHit('local|login', 'login');
      if (_db.registerFailure(key)) return accountLocked(MockDatabase.lockDuration.inSeconds);
      if (ipBlocked) return tooMany(_scopes['login']!.window.inSeconds);
      return _error(401, 'invalid_credentials', 'Usuário ou senha incorretos.');
    }
    _db.clearFailures(key);
    if (accountState(user['id'] as String) case final refused?) return refused; // 030
    return _signedIn(user['id'] as String, raw.trim(), body['remember'] as String?);
  }

  /// 030: conta em análise ou bloqueada (`status`, `statusReason`). `null` = ativa. Ao recusar, as
  /// sessões e os aparelhos lembrados da conta acabam. Bloqueado vence análise.
  ApiResponse? accountState(String userId) {
    final u = _db.users.where((u) => u['id'] == userId).firstOrNull;
    final status = u?['status'] as String? ?? 'active';
    if (status == 'active') return null;
    _db.revokeAllSessions(userId);
    for (final d in _remembered.values) {
      if (d.userId == userId) d.revoked = true;
    }
    if (status == 'suspended') {
      return ApiResponse(403, {
        'error': {
          'code': 'account_suspended',
          'message': 'Seu perfil foi bloqueado.',
          'details': {'reason': u!['statusReason'] ?? 'Não informado'},
        },
      });
    }
    return _error(403, 'account_under_review', 'Seu perfil está em análise.');
  }

  /// 026: o ADM suspendeu, colocou em análise ou mudou o papel: as sessões e os aparelhos
  /// lembrados da conta acabam.
  void endSessions(String userId) {
    _db.revokeAllSessions(userId);
    for (final d in _remembered.values) {
      if (d.userId == userId) d.revoked = true;
    }
  }

  /// Papéis que entram só com senha (024 FR-002a; 028).
  static const staffRoles = {'adm', 'entregador'};

  String? _roleOf(String userId) => _db.users.where((u) => u['id'] == userId).firstOrNull?['role'] as String?;

  ApiResponse _staffPasswordOnly(String role, {bool codeSent = false}) => ApiResponse(403, {
        'error': {
          'code': 'staff_password_only',
          'message': role == 'entregador' ? 'Contas de entregador entram só com senha.' : 'Contas ADM entram só com senha.',
          'details': {'role': role, 'codeSent': codeSent},
        },
      });

  ApiResponse _signedIn(String userId, String loginHint, String? mode, {int status = 200, Json extra = const {}}) {
    final session = _db.issueSession(userId);
    // Conta de equipe nunca é lembrada (024 FR-002a).
    final staff = staffRoles.contains(_roleOf(userId));
    final token = staff ? null : _randomToken();
    if (token != null) {
      _remembered[_hash(token)] = _Remembered(userId, session.token, loginHint, _now.add(rememberTtl));
    }
    final inBody = mode == 'body' || token == null;
    return ApiResponse(
      status,
      {
        'token': session.token,
        'expiresAt': session.expiresAt.toIso8601String(),
        'user': _db.userJson(userId),
        if (inBody && token != null) 'rememberToken': token,
        ...extra,
      },
      inBody ? const {} : {'set-cookie': '$cookieName=$token; HttpOnly; SameSite=Strict; Path=/v1/auth'},
    );
  }

  // ---------------------------------------------------------------- cadastro

  ApiResponse register(Json body) {
    final problems = MockAccountValidation.register(body);
    if (problems.isNotEmpty) return _validation(problems);
    final accepted = body['acceptedTerms'] as Map;
    final v = currentVersions();
    if (accepted['termsVersion'] != v.terms || accepted['privacyVersion'] != v.privacy) return _outdated();
    final gate = _ipGate('register');
    if (gate != null) return gate;
    final email = MockAccountValidation.normalizeEmail(body['email'] as String);
    final username = (body['username'] as String).trim().toLowerCase();
    if (_db.users.any((u) => u['email'] == email)) {
      return _error(409, 'email_taken', 'Este e-mail já tem conta. Entre ou recupere a senha.');
    }
    if (_db.users.any((u) => (u['username'] as String).toLowerCase() == username)) {
      return _error(409, 'username_taken', 'Este nome de usuário já está em uso. Escolha outro.');
    }
    final id = 'u_${_randomToken(6).toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '')}';
    _db.users.add({
      'id': id,
      'name': (body['name'] as String).trim(),
      'email': email,
      'username': username,
      'role': UserRole.cliente.apiValue,
      'passwordHash': MockDatabase.testHash(body['password'] as String),
      'avatarUrl': null,
      'memberSince': _now.toIso8601String(),
      'address': null,
      'provider': 'password',
      'emailConfirmed': true,
    });
    acceptances.add({'userId': id, 'termsVersion': v.terms, 'privacyVersion': v.privacy});
    _db.coupons.welcome(id); // 022-A (R8)
    return _signedIn(id, email, body['remember'] as String?, status: 201, extra: {'emailConfirmation': 'auto_approved'});
  }

  // ---------------------------------------------------------- Google e Apple

  static const _grants = {
    'demo-google': ('google', 'demo-google-bia', 'bia.google@coffee.dev', 'Bia Google'),
    'demo-apple': ('apple', 'demo-apple-caio', 'caio.apple@coffee.dev', 'Caio Apple'),
  };

  ApiResponse external(Json body) {
    final problems = MockAccountValidation.external(body);
    if (problems.isNotEmpty) return _validation(problems);
    final ipLocked = _ipLocked('local|login');
    if (ipLocked != null) return tooMany(ipLocked);
    final g = _grants[body['grant']];
    if (g == null || g.$1 != body['provider']) {
      _ipHit('local|login', 'login');
      return _error(401, 'invalid_grant', 'Não foi possível entrar com essa conta. Tente de novo.');
    }
    var userId = externalIdentities['${g.$1}|${g.$2}'];
    if (userId == null) {
      userId = 'u_${_randomToken(6).toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '')}';
      _db.users.add({
        'id': userId,
        'name': g.$4,
        'email': g.$3,
        'username': 'cliente${_db.users.length}',
        'role': UserRole.cliente.apiValue,
        'passwordHash': null,
        'avatarUrl': null,
        'memberSince': _now.toIso8601String(),
        'address': null,
        'provider': g.$1,
        'emailConfirmed': true,
      });
      externalIdentities['${g.$1}|${g.$2}'] = userId;
      _db.coupons.welcome(userId); // 022-A (R8)
    }
    if (accountState(userId) case final refused?) return refused; // 030
    // 024 FR-002a/b: conta de equipe não entra por Google/Apple; sem senha, recebe o código.
    final role = _roleOf(userId);
    if (role != null && staffRoles.contains(role)) {
      final user = _db.users.firstWhere((u) => u['id'] == userId);
      final codeSent = user['passwordHash'] == null;
      if (codeSent) _sendCode(userId);
      return _staffPasswordOnly(role, codeSent: codeSent);
    }
    return _signedIn(userId, g.$3, body['remember'] as String?);
  }

  // ----------------------------------------------------------- conta lembrada

  static String? _tokenFrom(Json body, Map<String, String> headers) {
    final b = body['rememberToken'];
    if (b is String && b.isNotEmpty) return b;
    final cookie = headers['cookie'];
    if (cookie == null) return null;
    for (final part in cookie.split(';')) {
      final i = part.indexOf('=');
      if (i > 0 && part.substring(0, i).trim() == cookieName) return part.substring(i + 1).trim();
    }
    return null;
  }

  ({String hash, _Remembered device})? _findDevice(String? token) {
    if (token == null || token.isEmpty || token.length > 100) return null;
    final hash = _hash(token);
    final d = _remembered[hash];
    if (d != null && !d.revoked && d.expires.isAfter(_now)) return (hash: hash, device: d);
    // Reuso de um lembrete já girado: esquece o aparelho.
    for (final e in _remembered.entries) {
      if (e.value.previousHash == hash && !e.value.revoked) {
        e.value.revoked = true;
        _db.revokeToken(e.value.sessionToken);
      }
    }
    return null;
  }

  ApiResponse remembered(Json body, Map<String, String> headers) {
    final problems = MockAccountValidation.rememberToken(body['rememberToken']);
    if (problems.isNotEmpty) return _validation(problems);
    final found = _findDevice(_tokenFrom(body, headers));
    if (found == null) return _rememberedNotFound();
    if (accountState(found.device.userId) case final refused?) return refused; // 030
    final u = _db.users.firstWhere((u) => u['id'] == found.device.userId);
    if (staffRoles.contains(u['role'])) return _staffPasswordOnly(u['role'] as String);
    return ApiResponse(200, {
      'name': u['name'],
      'avatarUrl': u['avatarUrl'],
      'initials': initialsOf(u['name'] as String),
      'loginHint': found.device.loginHint,
      'provider': u['provider'] ?? 'password',
      'sessionActive': _db.userForToken(found.device.sessionToken) != null,
    });
  }

  ApiResponse resume(Json body, Map<String, String> headers) {
    final problems = MockAccountValidation.rememberToken(body['rememberToken']);
    if (problems.isNotEmpty) return _validation(problems);
    final fromBody = body['rememberToken'] != null;
    final found = _findDevice(_tokenFrom(body, headers));
    if (found == null) return _rememberedNotFound();
    final d = found.device;
    if (accountState(d.userId) case final refused?) return refused; // 030
    final role = _roleOf(d.userId);
    if (role != null && staffRoles.contains(role)) return _staffPasswordOnly(role);
    if (_db.userForToken(d.sessionToken) == null) {
      return _error(401, 'session_expired', 'Sua sessão terminou. Digite a senha para entrar.');
    }
    _db.revokeToken(d.sessionToken);
    final session = _db.issueSession(d.userId);
    final token = _randomToken();
    _remembered.remove(found.hash);
    _remembered[_hash(token)] = _Remembered(d.userId, session.token, d.loginHint, _now.add(rememberTtl))
      ..previousHash = found.hash;
    return ApiResponse(
      200,
      {
        'token': session.token,
        'expiresAt': session.expiresAt.toIso8601String(),
        'user': _db.userJson(d.userId),
        if (fromBody) 'rememberToken': token,
      },
      fromBody ? const {} : {'set-cookie': '$cookieName=$token; HttpOnly; SameSite=Strict; Path=/v1/auth'},
    );
  }

  ApiResponse _rememberedNotFound() => _error(404, 'remembered_not_found', 'Não encontramos uma conta lembrada neste aparelho.');

  /// Logout: esquece os aparelhos ligados à sessão.
  ApiResponse logout(String sessionToken) {
    for (final d in _remembered.values) {
      if (d.sessionToken == sessionToken) d.revoked = true;
    }
    _db.revokeToken(sessionToken);
    return const ApiResponse(204, null, {'set-cookie': '$cookieName=; Path=/v1/auth; Max-Age=0'});
  }

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  // ------------------------------------------------------------ recuperação

  ApiResponse forgot(Json body) {
    final problems = MockAccountValidation.forgot(body);
    if (problems.isNotEmpty) return _validation(problems);
    final gate = _ipGate('recovery');
    if (gate != null) return gate;
    final user = _findUser(MockAccountValidation.normalizeIdentifier(body['identifier'] as String));
    if (user != null) {
      final id = user['id'] as String;
      final last = _lastResetRequest[id];
      if (last == null || _now.difference(last) >= const Duration(seconds: 60)) {
        _lastResetRequest[id] = _now;
        if (user['passwordHash'] == null && !staffRoles.contains(user['role'])) {
          final name = user['provider'] == 'apple' ? 'Apple' : 'Google';
          _mail(id, 'Sua conta Coffee Shop entra pelo $name',
              'Esta conta não tem senha: ela entra pelo botão "Continuar com $name". Se não foi você que pediu, ignore este e-mail.');
        } else {
          _sendCode(id);
        }
      }
    }
    return const ApiResponse(202, {'message': 'Se existir uma conta, enviamos um código.'});
  }

  /// Código de 6 dígitos na caixa de demonstração (005; 024 FR-002b para a equipe sem senha).
  void _sendCode(String id) {
    _lastResetRequest[id] = _now;
    final code = (_random.nextInt(900000) + 100000).toString();
    _resets[id] = _Reset(MockDatabase.testHash(code), _now.add(codeTtl));
    _mail(id, 'Seu código do Coffee Shop',
        'Seu código para criar uma senha nova é $code. Ele vale por 15 minutos e só uma vez. Se não foi você que pediu, ignore este e-mail.');
  }

  void _mail(String userId, String subject, String body) =>
      inbox.insert(0, {'userId': userId, 'subject': subject, 'body': body, 'createdAt': _now.toIso8601String()});

  ApiResponse resetPassword(Json body) {
    final problems = MockAccountValidation.reset(body);
    if (problems.isNotEmpty) return _validation(problems);
    final gate = _ipGate('recovery', count: false);
    if (gate != null) return gate;
    final user = _findUser(MockAccountValidation.normalizeIdentifier(body['identifier'] as String));
    final r = user == null ? null : _resets[user['id']];
    final valid = r != null && !r.used && r.attempts < 5 && r.expires.isAfter(_now);
    if (!valid || r.codeHash != MockDatabase.testHash(body['code'] as String)) {
      if (valid) {
        r.attempts++;
        if (r.attempts >= 5) r.used = true;
      }
      if (_ipHit('local|recovery', 'recovery')) return tooMany(_scopes['recovery']!.window.inSeconds);
      return _error(400, 'invalid_code', 'Código inválido ou vencido. Peça um novo.');
    }
    r.used = true;
    final id = user!['id'] as String;
    user['passwordHash'] = MockDatabase.testHash(body['newPassword'] as String);
    _db.revokeAllSessions(id);
    for (final d in _remembered.values) {
      if (d.userId == id) d.revoked = true;
    }
    _db.clearFailures('user:$id');
    return const ApiResponse(204);
  }

  ApiResponse demoInbox(bool demoMode, Map<String, String> query) {
    if (!demoMode) return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
    final to = query['to'];
    final problems = MockAccountValidation.identifierField(to, 'to');
    if (problems.isNotEmpty) return _validation(problems);
    final user = _findUser(MockAccountValidation.normalizeIdentifier(to!));
    final messages = user == null
        ? const <Json>[]
        : inbox.where((m) => m['userId'] == user['id']).take(5).map((m) => {
              'subject': m['subject'],
              'body': m['body'],
              'createdAt': m['createdAt'],
            }).toList();
    return ApiResponse(200, {'messages': messages});
  }

  // ------------------------------------------------------------------ foto

  static String? sniff(List<int> b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    if (b.length < png.length) return null;
    for (var i = 0; i < png.length; i++) {
      if (b[i] != png[i]) return null;
    }
    return 'image/png';
  }

  ApiResponse uploadAvatar(String userId, List<int>? bytes) {
    final data = bytes ?? const <int>[];
    if (data.length > 5 * 1024 * 1024) return _error(413, 'payload_too_large', 'A foto passa de 5 MB. Escolha outra.');
    final type = sniff(data);
    if (type == null) return _error(415, 'unsupported_media_type', 'Envie uma foto JPG ou PNG.');
    avatars.removeWhere((_, a) => a.userId == userId);
    final id = _randomToken(18);
    avatars[id] = (type: type, bytes: List.of(data), userId: userId);
    _db.users.firstWhere((u) => u['id'] == userId)['avatarUrl'] = '/v1/avatars/$id';
    return ApiResponse(200, _db.userJson(userId));
  }


  // ------------------------------------------------------------ perfil (010, 1.5.0)

  final _passwordFailures = <String, ({int count, DateTime? lockedUntil})>{};

  /// 021-B: esquece os aparelhos lembrados e as falhas de senha da conta excluída.
  void forgetUser(String userId) {
    _remembered.removeWhere((_, d) => d.userId == userId);
    _passwordFailures.remove(userId);
  }

  /// `PATCH /me`.
  ApiResponse updateProfile(String userId, Json body) {
    final problems = MockAccountValidation.profileUpdate(body);
    if (problems.isNotEmpty) return _validation(problems);
    final u = _db.users.firstWhere((u) => u['id'] == userId);
    final username = (body['username'] as String?)?.trim().toLowerCase();
    if (username != null &&
        _db.users.any((o) => o['id'] != userId && (o['username'] as String).toLowerCase() == username)) {
      return _error(409, 'username_taken', 'Este nome de usuário já está em uso. Escolha outro.');
    }
    if (body['name'] is String) u['name'] = (body['name'] as String).trim();
    if (username != null) u['username'] = username;
    return ApiResponse(200, _db.userJson(userId));
  }

  /// `PUT /me/email` (confirmação simulada, como no cadastro).
  ApiResponse changeEmail(String userId, Json body) {
    final problems = MockAccountValidation.emailChange(body);
    if (problems.isNotEmpty) return _validation(problems);
    final check = checkPassword(userId, body['password'], 'password');
    if (check != null) return check;
    final email = MockAccountValidation.normalizeEmail(body['email'] as String);
    if (_db.users.any((o) => o['id'] != userId && o['email'] == email)) {
      return _error(409, 'email_taken', 'Este e-mail já está em uso.');
    }
    final u = _db.users.firstWhere((u) => u['id'] == userId);
    u['email'] = email;
    u['emailConfirmed'] = true;
    return ApiResponse(200, _db.userJson(userId));
  }

  /// `PUT /me/password`: encerra as outras sessões e os lembretes; a atual continua.
  ApiResponse changePassword(String userId, String token, Json body) {
    final problems = MockAccountValidation.passwordChange(body);
    if (problems.isNotEmpty) return _validation(problems);
    final check = checkPassword(userId, body['currentPassword'], 'currentPassword');
    if (check != null) return check;
    _db.users.firstWhere((u) => u['id'] == userId)['passwordHash'] =
        MockDatabase.testHash(body['newPassword'] as String);
    _db.revokeOtherSessions(userId, token);
    _remembered.removeWhere((_, d) => d.userId == userId && d.sessionToken != token);
    return const ApiResponse(204, null);
  }

  /// Confere a senha atual quando a conta tem senha (5 erros em 15 min → 429). `null` = segue.
  ApiResponse? checkPassword(String userId, Object? given, String field) {
    final hash = _db.users.firstWhere((u) => u['id'] == userId)['passwordHash'];
    if (hash == null) return null; // conta Google/Apple sem senha local
    if (given is! String || given.isEmpty) return _validation([MockAccountValidation.field(field, 'required')]);
    final f = _passwordFailures[userId];
    final until = f?.lockedUntil;
    if (until != null && until.isAfter(_now)) {
      return _error(429, 'too_many_attempts', 'Muitas tentativas. Tente de novo em alguns minutos.',
          {'retryAfterSeconds': (until.difference(_now).inMilliseconds / 1000).ceil()});
    }
    if (MockDatabase.testHash(given) != hash) {
      final count = (until != null ? 0 : (f?.count ?? 0)) + 1;
      _passwordFailures[userId] = (count: count, lockedUntil: count >= 5 ? _now.add(MockDatabase.lockDuration) : null);
      return _validation([MockAccountValidation.field(field, 'invalid')]);
    }
    _passwordFailures.remove(userId);
    return null;
  }

  ApiResponse removeAvatar(String userId) {
    avatars.removeWhere((_, a) => a.userId == userId);
    _db.users.firstWhere((u) => u['id'] == userId)['avatarUrl'] = null;
    return ApiResponse(200, _db.userJson(userId));
  }

  ApiResponse avatar(String id) {
    final a = MockAccountValidation.avatarId.hasMatch(id) ? avatars[id] : null;
    if (a == null) return _error(404, 'not_found', 'Foto não encontrada.');
    return ApiResponse(200, null, {'content-type': a.type, 'x-content-type-options': 'nosniff'}, a.bytes);
  }

  // ------------------------------------------------------------------ termos

  Json? _doc(String type) {
    Json? best;
    for (final d in legalDocs.where((d) => d['type'] == type)) {
      if (best == null || _cmp(d['version'] as String, best['version'] as String) > 0) best = d;
    }
    return best;
  }

  ApiResponse legalVersions() => ApiResponse(200, {
        for (final t in MockAccountValidation.legalTypes)
          t: {'version': _doc(t)!['version'], 'effectiveAt': _doc(t)!['effectiveAt']},
      });

  ApiResponse legalDocument(String type) {
    // 017: as políticas de cancelamento são lidas, mas não entram no aceite nem no `GET /legal`.
    final d = MockAccountValidation.legalTypes.contains(type) || type == 'cancellation' ? _doc(type) : null;
    if (d == null) return _error(404, 'not_found', 'Documento não encontrado.');
    // 017 R5 e 025 FR-006: a taxa configurada no texto, como no servidor.
    final percent = _db.operation.fees['cancellationPercent'] ?? 10;
    final text = percent == percent.roundToDouble() ? '${percent.round()}' : '$percent';
    return ApiResponse(200, {...d, 'body': (d['body'] as String).replaceAll('{{taxa}}', text)});
  }

  ApiResponse accept(String userId, Json body) {
    final problems = [
      ...MockAccountValidation.acceptedTerms(body, 'body'),
      for (final key in body.keys)
        if (key != 'termsVersion' && key != 'privacyVersion') MockAccountValidation.field(key, 'unknown'),
    ].map((p) => {...p, 'field': p['field']!.replaceFirst('body.', '')}).toList();
    if (problems.isNotEmpty) return _validation(problems);
    final v = currentVersions();
    if (body['termsVersion'] != v.terms || body['privacyVersion'] != v.privacy) return _outdated();
    if (!hasAccepted(userId)) acceptances.add({'userId': userId, 'termsVersion': v.terms, 'privacyVersion': v.privacy});
    return ApiResponse(200, _db.userJson(userId));
  }

  ApiResponse publishLegal(bool keyOk, String type, Json body, {String? adminId}) {
    if (!keyOk) return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
    final current = MockAccountValidation.legalTypes.contains(type) ? _doc(type) : null;
    if (current == null) return _error(404, 'not_found', 'Documento não encontrado.');
    final problems = MockAccountValidation.changesSummary(body);
    if (problems.isNotEmpty) return _validation(problems);
    final parts = (current['version'] as String).split('.').map(int.parse).toList();
    final next = parts[1] >= 999 ? '${parts[0] + 1}.0' : '${parts[0]}.${parts[1] + 1}';
    final doc = {
      ...current,
      'version': next,
      'effectiveAt': _now.toIso8601String(),
      'changesSummary': (body['changesSummary'] as String).trim(),
    };
    legalDocs.add(doc);
    if (adminId != null) {
      _db.admin.record(adminId, 'demo.legal_publish', 'legal', targetId: type, after: {'version': next});
    }
    return ApiResponse(200, doc);
  }

  ApiResponse _outdated() => _error(
      409, 'terms_outdated', 'Os termos foram atualizados. Leia a versão nova e aceite para continuar.', _currentDetails());

  // ---------------------------------------------------------------- endereço

  static String? normalizeCep(Object? value) {
    if (value is! String || value.length > 9) return null;
    final v = value.trim();
    final digits = RegExp(r'^\d{5}-\d{3}$').hasMatch(v) ? v.replaceFirst('-', '') : v;
    return MockAccountValidation.cep.hasMatch(digits) ? digits : null;
  }

  static bool inPalmasRange(String cep) {
    final n = int.tryParse(cep);
    return n != null && n >= 77000000 && n <= 77299999;
  }

  /// Base simulada (a mesma do `SimulatedCepProvider` do servidor).
  static const cepBase = <String, (String city, String state, String? street, String? district)?>{
    '77006002': ('Palmas', 'TO', 'Quadra ACSU NE 10 Avenida Siqueira Campos', 'Plano Diretor Norte'),
    '77001002': ('Palmas', 'TO', 'Praça Girassóis', 'Plano Diretor Norte'),
    '77064540': ('Palmas', 'TO', 'Rua 1', 'Centro (Taquaralto)'),
    '77015202': ('Palmas', 'TO', 'Quadra ACSU SO 20 Avenida NS 1', 'Plano Diretor Sul'),
    '77500564': ('Porto Nacional', 'TO', 'Rua 2', 'Loteamento São José'),
    '01001000': ('São Paulo', 'SP', 'Praça da Sé', 'Sé'),
    '77060000': null,
  };

  ApiResponse? _cepLimit(String userId) => _ipGate('cep', who: 'user:$userId');

  ({Json? json, ApiResponse? error}) _resolve(String cep) {
    final cached = _cepCache[cep];
    (String, String, String?, String?)? found;
    String source;
    if (cached != null && cached.expires.isAfter(_now)) {
      final r = cached.result;
      found = r == null ? null : (r['city'] as String, r['state'] as String, r['street'] as String?, r['district'] as String?);
      source = 'cache';
    } else if (cepOffline) {
      if (!inPalmasRange(cep)) return (json: null, error: _outside());
      return (json: {'cep': cep, 'street': null, 'district': null, 'city': 'Palmas', 'state': 'TO', 'source': 'fallback'}, error: null);
    } else {
      found = cepBase.containsKey(cep) ? cepBase[cep] : (inPalmasRange(cep) ? ('Palmas', 'TO', null, null) : null);
      source = 'viacep';
      _cepCache[cep] = (
        result: found == null ? null : {'city': found.$1, 'state': found.$2, 'street': found.$3, 'district': found.$4},
        expires: _now.add(found == null ? const Duration(days: 1) : const Duration(days: 30)),
      );
    }
    if (found == null) return (json: null, error: _error(404, 'cep_not_found', 'CEP não encontrado. Confira os números.'));
    if (found.$1.toLowerCase() != 'palmas' || found.$2.toUpperCase() != 'TO') return (json: null, error: _outside());
    return (
      json: {'cep': cep, 'street': found.$3, 'district': found.$4, 'city': 'Palmas', 'state': 'TO', 'source': source},
      error: null,
    );
  }

  ApiResponse cep(String userId, String raw) {
    final limited = _cepLimit(userId);
    if (limited != null) return limited;
    final cep = normalizeCep(Uri.decodeComponent(raw));
    if (cep == null) return _invalidCep();
    final r = _resolve(cep);
    return r.error ?? ApiResponse(200, r.json);
  }

  ApiResponse saveAddress(String userId, Json body) {
    final cep = normalizeCep(body['cep']);
    if (cep == null) return _invalidCep();
    final problems = MockAccountValidation.address(body);
    if (problems.isNotEmpty) return _validation(problems);
    final limited = _cepLimit(userId);
    if (limited != null) return limited;
    final r = _resolve(cep);
    if (r.error != null) return r.error!;
    Json? point;
    if (body['point'] != null) {
      final p = MockMap.parsePoint(body['point']);
      if (p == null) return _validation([{'field': 'point', 'rule': 'format'}]);
      if (!MockMap.inPalmas(p)) return _outside();
      point = MockMap.point(p);
    }
    String? optional(String k) {
      final v = body[k];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final a = <String, dynamic>{
      'cep': cep,
      'street': (body['street'] as String).trim(),
      'district': (body['district'] as String).trim(),
      'block': (body['block'] as String).trim(),
      'lot': (body['lot'] as String).trim(),
      'complement': optional('complement'),
      'reference': optional('reference'),
      if (point != null) 'point': point,
    };
    addresses[userId] = a;
    _db.users.firstWhere((u) => u['id'] == userId)['address'] = {
      'title': 'Casa',
      'line': formatAddress(a['block'] as String, a['street'] as String, a['lot'] as String, a['district'] as String),
    };
    return ApiResponse(200, _deliveryJson(a));
  }

  /// 014-B: ponto provável (sempre o plano B no simulador), sem gravar nada.
  ApiResponse locate(String userId, Json body) {
    final cep = normalizeCep(body['cep']);
    if (cep == null) return _invalidCep();
    final problems = MockAccountValidation.address(body);
    if (problems.isNotEmpty) return _validation(problems);
    final limited = _cepLimit(userId);
    if (limited != null) return limited;
    final r = _resolve(cep);
    if (r.error != null) return r.error!;
    return ApiResponse(200, _db.map.locateJson(cep, body['district'] as String));
  }

  /// 014-B: trajeto, distância e taxa até o ponto, sem gravar nada.
  ApiResponse preview(String userId, Json body) {
    final p = MockMap.parsePoint(body['point']);
    if (p == null) return _validation([{'field': 'point', 'rule': 'format'}]);
    final limited = _cepLimit(userId);
    if (limited != null) return limited;
    if (!MockMap.inPalmas(p)) return _outside();
    return ApiResponse(200, _db.map.previewJson(p));
  }

  ApiResponse _invalidCep() => _error(422, 'invalid_cep', 'Informe um CEP com 8 dígitos.');
  ApiResponse _outside() => _error(422, 'outside_service_area', 'Entregamos apenas em Palmas - TO.');

  // ------------------------------------------------------------------ comum

  static ApiResponse _validation(List<Map<String, String>> fields) =>
      _error(400, 'validation_error', 'Dados inválidos.', {'fields': fields});

  static ApiResponse _error(int status, String code, String message, [Json? details]) => ApiResponse(status, {
        'error': {'code': code, 'message': message, if (details != null) 'details': details},
      });
}

/// Endereços do seed (os mesmos do servidor, `seed_base.dart`). Davi fica sem.
const mockSeedAddresses = <String, Json>{
  'u_1': {
    'cep': '77006002',
    'street': 'Alameda 5',
    'district': 'Plano Diretor Norte',
    'block': 'Quadra 104 Norte',
    'lot': '10',
    'complement': null,
    'reference': null,
  },
  'u_bia': {
    'cep': '77064540',
    'street': 'Rua 1',
    'district': 'Centro (Taquaralto)',
    'block': 'Quadra 12',
    'lot': '5',
    'complement': null,
    'reference': null,
  },
  'u_caio': {
    'cep': '77015202',
    'street': 'Avenida NS 1',
    'district': 'Plano Diretor Sul',
    'block': 'ACSU SO 20',
    'lot': '3',
    'complement': null,
    'reference': null,
  },
};

class _Remembered {
  _Remembered(this.userId, this.sessionToken, this.loginHint, this.expires);
  final String userId;
  final String sessionToken;
  final String loginHint;
  final DateTime expires;
  String? previousHash;
  bool revoked = false;
}

class _Reset {
  _Reset(this.codeHash, this.expires);
  final String codeHash;
  final DateTime expires;
  int attempts = 0;
  bool used = false;
}
