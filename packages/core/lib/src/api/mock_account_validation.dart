import '../models/models.dart';

/// Validação das rotas da onda 2 no simulador — **cópia** de
/// `server/lib/src/validation/validator.dart` (005 R10, 021-A R5, 014-A R5), para o simulador e o
/// servidor responderem igual na bateria de contrato. Mudou lá, muda aqui.
abstract final class MockAccountValidation {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _control = RegExp(r'[\x00-\x1F\x7F]');
  static final username = RegExp(r'^[a-z][a-z0-9._]{2,19}$');
  static final code = RegExp(r'^\d{6}$');
  static final legalVersion = RegExp(r'^\d{1,3}\.\d{1,3}$');
  static final avatarId = RegExp(r'^[A-Za-z0-9_-]{16,64}$');
  static final cep = RegExp(r'^\d{8}$');
  static final _letter = RegExp(r'[A-Za-zÀ-ÿ]');
  static final _digit = RegExp(r'\d');
  static final _addressText = RegExp(r'^[\p{L}\p{N} .,\-/º°ª]+$', unicode: true);
  static final _blockText = RegExp(r'^[\p{L}\p{N} \-]+$', unicode: true);
  static final _lotText = RegExp(r'^[\p{L}\p{N}\-]+$', unicode: true);

  static const providers = {'google', 'apple'};
  static const legalTypes = {'terms', 'privacy', 'credits'};

  static Map<String, String> field(String name, String rule) => {'field': name, 'rule': rule};
  static bool hasControl(String value) => _control.hasMatch(value);
  static String normalizeEmail(String email) => email.trim().toLowerCase();
  static String normalizeIdentifier(String value) => value.trim().toLowerCase();

  // ------------------------------------------------------------------- conta (005)

  /// `POST /auth/login` (1.1.0): `identifier` (e-mail ou usuário) ou `email` (apelido da 1.0.0).
  static List<Map<String, String>> login(Json body) {
    final out = <Map<String, String>>[];
    if (body.containsKey('identifier')) {
      out.addAll(identifierField(body['identifier']));
      if (body.containsKey('email')) out.add(field('email', 'unknown'));
    } else {
      out.addAll(emailField(body['email'], 'email'));
    }
    final password = body['password'];
    if (password == null) {
      out.add(field('password', 'required'));
    } else if (password is! String) {
      out.add(field('password', 'type'));
    } else if (password.length < 6 || password.length > 128) {
      out.add(field('password', 'length'));
    }
    out.addAll(remember(body['remember']));
    out.addAll(_unknown(body, {'email', 'password', 'identifier', 'remember'}));
    return out;
  }

  /// `identifier`: 1–254, sem controle. Com `@` precisa ser e-mail; sem `@`, usuário.
  static List<Map<String, String>> identifierField(Object? value, [String name = 'identifier']) {
    if (value == null) return [field(name, 'required')];
    if (value is! String) return [field(name, 'type')];
    final v = value.trim();
    if (v.isEmpty || v.length > 254) return [field(name, 'length')];
    if (hasControl(v)) return [field(name, 'format')];
    if (v.contains('@') && !_email.hasMatch(v)) return [field(name, 'format')];
    return const [];
  }

  /// E-mail: 3–254, formato simples e **sem quebras de linha** (injeção de cabeçalho, R10).
  static List<Map<String, String>> emailField(Object? value, [String name = 'email']) {
    if (value == null) return [field(name, 'required')];
    if (value is! String) return [field(name, 'type')];
    final e = value.trim();
    if (e.length < 3 || e.length > 254) return [field(name, 'length')];
    if (hasControl(value) || !_email.hasMatch(e)) return [field(name, 'format')];
    return const [];
  }

  /// `remember`: `cookie` ou `body` (opcional).
  static List<Map<String, String>> remember(Object? value) {
    if (value == null) return const [];
    if (value is! String || (value != 'cookie' && value != 'body')) return [field('remember', 'enum')];
    return const [];
  }

  /// Senha nova (cadastro e recuperação): 8–72, ao menos uma letra e um número. Cada regra que
  /// falta vira um problema, para o app listar os requisitos (`min_length`, `letter`, `digit`).
  static List<Map<String, String>> newPassword(Object? value, [String name = 'password']) {
    if (value == null) return [field(name, 'required')];
    if (value is! String) return [field(name, 'type')];
    final out = <Map<String, String>>[];
    if (value.length < 8) out.add(field(name, 'min_length'));
    if (value.length > 72) out.add(field(name, 'max_length'));
    if (!_letter.hasMatch(value)) out.add(field(name, 'letter'));
    if (!_digit.hasMatch(value)) out.add(field(name, 'digit'));
    return out;
  }

  /// `POST /auth/register`.
  static List<Map<String, String>> register(Json body) {
    final out = <Map<String, String>>[];
    final name = body['name'];
    if (name == null) {
      out.add(field('name', 'required'));
    } else if (name is! String) {
      out.add(field('name', 'type'));
    } else if (name.trim().isEmpty || name.trim().length > 80) {
      out.add(field('name', 'length'));
    } else if (hasControl(name)) {
      out.add(field('name', 'format'));
    }
    final user = body['username'];
    if (user == null) {
      out.add(field('username', 'required'));
    } else if (user is! String) {
      out.add(field('username', 'type'));
    } else if (!username.hasMatch(user.trim().toLowerCase())) {
      out.add(field('username', 'format'));
    }
    out.addAll(emailField(body['email']));
    out.addAll(newPassword(body['password']));
    out.addAll(acceptedTerms(body['acceptedTerms']));
    out.addAll(remember(body['remember']));
    out.addAll(_unknown(body, {'name', 'username', 'email', 'password', 'acceptedTerms', 'remember'}));
    return out;
  }

  /// `PATCH /me` (010): ao menos um campo; mesmas regras do cadastro.
  static List<Map<String, String>> profileUpdate(Json body) {
    final out = <Map<String, String>>[];
    if (body.isEmpty) return [field('body', 'required')];
    final name = body['name'];
    if (body.containsKey('name')) {
      if (name is! String) {
        out.add(field('name', 'type'));
      } else if (name.trim().isEmpty || name.trim().length > 80) {
        out.add(field('name', 'length'));
      } else if (hasControl(name)) {
        out.add(field('name', 'format'));
      }
    }
    final user = body['username'];
    if (body.containsKey('username')) {
      if (user is! String) {
        out.add(field('username', 'type'));
      } else if (!username.hasMatch(user.trim().toLowerCase())) {
        out.add(field('username', 'format'));
      }
    }
    out.addAll(_unknown(body, {'name', 'username'}));
    return out;
  }

  /// `PUT /me/email` (010).
  static List<Map<String, String>> emailChange(Json body) => [
        ...emailField(body['email']),
        ..._secret(body['password'], 'password', required: false),
        ..._unknown(body, {'email', 'password'}),
      ];

  /// `PUT /me/password` (010).
  static List<Map<String, String>> passwordChange(Json body) => [
        ..._secret(body['currentPassword'], 'currentPassword', required: false),
        ...newPassword(body['newPassword'], 'newPassword'),
        ..._unknown(body, {'currentPassword', 'newPassword'}),
      ];

  static List<Map<String, String>> _secret(Object? value, String name, {required bool required}) {
    if (value == null) return required ? [field(name, 'required')] : const [];
    if (value is! String) return [field(name, 'type')];
    if (value.isEmpty || value.length > 128) return [field(name, 'length')];
    return const [];
  }

  /// `POST /auth/external`.
  static List<Map<String, String>> external(Json body) {
    final out = <Map<String, String>>[];
    final provider = body['provider'];
    if (provider == null) {
      out.add(field('provider', 'required'));
    } else if (provider is! String || !providers.contains(provider)) {
      out.add(field('provider', 'enum'));
    }
    final grant = body['grant'];
    if (grant == null) {
      out.add(field('grant', 'required'));
    } else if (grant is! String) {
      out.add(field('grant', 'type'));
    } else if (grant.isEmpty || grant.length > 200 || hasControl(grant)) {
      out.add(field('grant', 'format'));
    }
    out.addAll(remember(body['remember']));
    out.addAll(_unknown(body, {'provider', 'grant', 'remember'}));
    return out;
  }

  /// Lembrete no corpo (`remembered`, `resume`): até 100 caracteres base64url.
  static List<Map<String, String>> rememberToken(Object? value) {
    if (value == null) return const [];
    if (value is! String || value.length > 100 || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value)) {
      return [field('rememberToken', 'format')];
    }
    return const [];
  }

  /// `POST /auth/password/forgot`.
  static List<Map<String, String>> forgot(Json body) => [
        ...identifierField(body['identifier']),
        ..._unknown(body, {'identifier'}),
      ];

  /// `POST /auth/password/reset`.
  static List<Map<String, String>> reset(Json body) {
    final out = <Map<String, String>>[...identifierField(body['identifier'])];
    final c = body['code'];
    if (c == null) {
      out.add(field('code', 'required'));
    } else if (c is! String || !code.hasMatch(c)) {
      out.add(field('code', 'format'));
    }
    out.addAll(newPassword(body['newPassword'], 'newPassword'));
    out.addAll(_unknown(body, {'identifier', 'code', 'newPassword'}));
    return out;
  }

  // ------------------------------------------------------------------ termos (021-A)

  /// `acceptedTerms` / corpo de `POST /me/legal-acceptance`.
  static List<Map<String, String>> acceptedTerms(Object? value, [String name = 'acceptedTerms']) {
    if (value == null) return [field(name, 'required')];
    if (value is! Map) return [field(name, 'type')];
    final out = <Map<String, String>>[];
    for (final key in const ['termsVersion', 'privacyVersion']) {
      final v = value[key];
      if (v == null) {
        out.add(field('$name.$key', 'required'));
      } else if (v is! String || !legalVersion.hasMatch(v)) {
        out.add(field('$name.$key', 'format'));
      }
    }
    return out;
  }

  /// `changesSummary` da publicação de demonstração: 1–500, sem controle.
  static List<Map<String, String>> changesSummary(Json body) {
    final v = body['changesSummary'];
    if (v == null) return [field('changesSummary', 'required')];
    if (v is! String) return [field('changesSummary', 'type')];
    if (v.trim().isEmpty || v.length > 500) return [field('changesSummary', 'length')];
    if (hasControl(v)) return [field('changesSummary', 'format')];
    return const [];
  }

  // ---------------------------------------------------------------- endereço (014-A)

  /// CEP digitado: com ou sem hífen → 8 dígitos, ou `null` se não der.
  static String? normalizeCep(Object? value) {
    if (value is! String || value.length > 9) return null;
    final v = value.trim();
    final digits = RegExp(r'^\d{5}-\d{3}$').hasMatch(v) ? v.replaceFirst('-', '') : v;
    return cep.hasMatch(digits) ? digits : null;
  }

  /// `PUT /me/address` (o CEP é conferido à parte, com `invalid_cep`). `city`/`state` vindos do
  /// app são ignorados (fixos Palmas/TO).
  static List<Map<String, String>> address(Json body) {
    final out = <Map<String, String>>[];
    out.addAll(_addressPart(body['street'], 'street', 2, 120, _addressText));
    out.addAll(_addressPart(body['district'], 'district', 2, 80, _addressText));
    out.addAll(_addressPart(body['block'], 'block', 1, 30, _blockText));
    out.addAll(_addressPart(body['lot'], 'lot', 1, 10, _lotText));
    out.addAll(_optionalText(body['complement'], 'complement', 80));
    out.addAll(_optionalText(body['reference'], 'reference', 120));
    out.addAll(_unknown(body, {'cep', 'street', 'district', 'block', 'lot', 'complement', 'reference', 'city', 'state', 'point'}));
    return out;
  }

  static List<Map<String, String>> _addressPart(Object? value, String name, int min, int max, RegExp allowed) {
    if (value == null) return [field(name, 'required')];
    if (value is! String) return [field(name, 'type')];
    final v = value.trim();
    if (v.isEmpty) return [field(name, 'required')];
    if (v.length < min || v.length > max) return [field(name, 'length')];
    if (hasControl(value) || !allowed.hasMatch(v)) return [field(name, 'format')];
    return const [];
  }

  static List<Map<String, String>> _optionalText(Object? value, String name, int max) {
    if (value == null) return const [];
    if (value is! String) return [field(name, 'type')];
    if (value.length > max) return [field(name, 'length')];
    if (hasControl(value)) return [field(name, 'format')];
    return const [];
  }

  static List<Map<String, String>> _unknown(Json body, Set<String> allowed) => [
        for (final key in body.keys)
          if (!allowed.contains(key)) field(key, 'unknown'),
      ];

}
