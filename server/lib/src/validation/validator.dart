/// Validação central do servidor, **antes** do banco (001 research R8 — portão 1.5.0).
///
/// Cada função devolve a lista de problemas `{ field, rule }`; lista vazia = válido.
/// Tipo errado nunca vira exceção: vira um problema com `rule: type`.
/// Onda 2: campos de conta (005 research R10), termos (021-A R5) e endereço (014-A R5).
abstract final class Validator {
  static final id = RegExp(r'^[a-z0-9_]{1,40}$');
  static final idempotencyKey = RegExp(r'^[A-Za-z0-9_-]{16,64}$');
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

  static const sizes = {'S', 'M', 'L'};
  static const deliveryTypes = {'deliver', 'pick_up'};
  static const paymentMethods = {'pix', 'credit', 'debit'};
  static const providers = {'google', 'apple'};
  static const legalTypes = {'terms', 'privacy', 'credits', 'cancellation'};
  static const maxQueryLength = 60;
  static const maxItems = 30;

  static Map<String, String> field(String name, String rule) => {'field': name, 'rule': rule};

  static bool hasControl(String value) => _control.hasMatch(value);

  static String stripControl(String value) => value.replaceAll(_control, '');

  /// E-mail normalizado: sem espaços nas pontas e minúsculo.
  static String normalizeEmail(String email) => email.trim().toLowerCase();

  /// Identificador do login normalizado: e-mail ou usuário, minúsculo e sem espaços nas pontas.
  static String normalizeIdentifier(String value) => value.trim().toLowerCase();

  // ------------------------------------------------------------------- conta (005)

  /// `POST /auth/login` (1.1.0): `identifier` (e-mail ou usuário) ou `email` (apelido da 1.0.0).
  static List<Map<String, String>> login(Map<String, dynamic> body) {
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
  static List<Map<String, String>> register(Map<String, dynamic> body) {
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
  static List<Map<String, String>> profileUpdate(Map<String, dynamic> body) {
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
  static List<Map<String, String>> emailChange(Map<String, dynamic> body) => [
        ...emailField(body['email']),
        ..._secret(body['password'], 'password', required: false),
        ..._unknown(body, {'email', 'password'}),
      ];

  /// `PUT /me/password` (010).
  static List<Map<String, String>> passwordChange(Map<String, dynamic> body) => [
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
  static List<Map<String, String>> external(Map<String, dynamic> body) {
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
  static List<Map<String, String>> forgot(Map<String, dynamic> body) => [
        ...identifierField(body['identifier']),
        ..._unknown(body, {'identifier'}),
      ];

  /// `POST /auth/password/reset`.
  static List<Map<String, String>> reset(Map<String, dynamic> body) {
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
  static List<Map<String, String>> changesSummary(Map<String, dynamic> body) {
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
  static List<Map<String, String>> address(Map<String, dynamic> body) {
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

  static List<Map<String, String>> _unknown(Map<String, dynamic> body, Set<String> allowed) => [
        for (final key in body.keys)
          if (!allowed.contains(key)) field(key, 'unknown'),
      ];

  // ------------------------------------------------------------------- onda 1

  /// Parâmetros de `GET /products`.
  static List<Map<String, String>> productQuery(Map<String, String> query) {
    final out = <Map<String, String>>[];
    final categoryId = query['categoryId'];
    if (categoryId != null && !id.hasMatch(categoryId)) out.add(field('categoryId', 'format'));
    final q = query['q'];
    if (q != null && q.length > maxQueryLength) out.add(field('q', 'length'));
    return out;
  }

  /// Id de caminho.
  static List<Map<String, String>> pathId(String value) =>
      id.hasMatch(value) ? const [] : [field('id', 'format')];

  /// Corpo de `POST /orders/quote` e `POST /orders`. Itens vazios são tratados à parte
  /// (`400 empty_cart`); forma de pagamento fora da lista é `422 invalid_payment_method`.
  static List<Map<String, String>> orderBody(Map<String, dynamic> body, {required bool order}) {
    final out = <Map<String, String>>[];
    final deliveryType = body['deliveryType'];
    if (deliveryType == null) {
      out.add(field('deliveryType', 'required'));
    } else if (deliveryType is! String || !deliveryTypes.contains(deliveryType)) {
      out.add(field('deliveryType', 'enum'));
    }

    final items = body['items'];
    if (items != null && items is! List) {
      out.add(field('items', 'type'));
    } else if (items is List) {
      if (items.length > maxItems) out.add(field('items', 'maxItems'));
      for (var i = 0; i < items.length && i < maxItems; i++) {
        final item = items[i];
        final name = 'items[$i]';
        if (item is! Map) {
          out.add(field(name, 'type'));
          continue;
        }
        final productId = item['productId'];
        if (productId is! String || !id.hasMatch(productId)) {
          out.add(field('$name.productId', productId == null ? 'required' : 'format'));
        }
        final size = item['size'];
        if (size is! String || !sizes.contains(size)) {
          out.add(field('$name.size', size == null ? 'required' : 'enum'));
        }
        final quantity = item['quantity'];
        if (quantity is! int) {
          out.add(field('$name.quantity', quantity == null ? 'required' : 'type'));
        } else if (quantity < 1 || quantity > 20) {
          out.add(field('$name.quantity', 'range'));
        }
      }
    }

    if (order) {
      final payment = body['paymentMethod'];
      if (payment == null) {
        out.add(field('paymentMethod', 'required'));
      } else if (payment is! String || payment.length > 40 || hasControl(payment)) {
        out.add(field('paymentMethod', 'type'));
      }
      final address = body['address'];
      if (address != null) {
        if (address is! Map) {
          out.add(field('address', 'type'));
        } else {
          out.addAll(_text(address['title'], 'address.title', 60));
          out.addAll(_text(address['line'], 'address.line', 160));
        }
      }
    }
    return out;
  }

  // ------------------------------------------------------------------- onda 4 (007)

  static final cvv = RegExp(r'^[0-9]{3,4}$');

  /// Quantidade de uma linha do carrinho (1 a 20).
  static List<Map<String, String>> quantity(Object? value, [String name = 'quantity']) {
    if (value == null) return [field(name, 'required')];
    if (value is! int) return [field(name, 'type')];
    if (value < 1 || value > 20) return [field(name, 'range')];
    return const [];
  }

  /// `POST /me/cart/items`: `productId`, `size`, `quantity`.
  static List<Map<String, String>> cartItem(Map<String, dynamic> body) {
    final out = <Map<String, String>>[];
    final productId = body['productId'];
    if (productId is! String || !id.hasMatch(productId)) {
      out.add(field('productId', productId == null ? 'required' : 'format'));
    }
    final size = body['size'];
    if (size is! String || !sizes.contains(size)) out.add(field('size', size == null ? 'required' : 'enum'));
    out.addAll(quantity(body['quantity']));
    return out;
  }

  /// `card` e `expectedTotal` do `POST /orders` 1.3.0. O código de segurança nunca é ecoado.
  static List<Map<String, String>> orderPayment(Map<String, dynamic> body) {
    final out = <Map<String, String>>[];
    final card = body['card'];
    if (card != null) {
      if (card is! Map) {
        out.add(field('card', 'type'));
      } else {
        final savedCardId = card['savedCardId'];
        if (savedCardId is! String || !id.hasMatch(savedCardId)) {
          out.add(field('card.savedCardId', savedCardId == null ? 'required' : 'format'));
        }
        final code = card['cvv'];
        if (code is! String || !cvv.hasMatch(code)) out.add(field('card.cvv', code == null ? 'required' : 'format'));
      }
    }
    final expected = body['expectedTotal'];
    if (expected != null && (expected is! num || expected < 0 || expected > 100000)) {
      out.add(field('expectedTotal', expected is num ? 'range' : 'type'));
    }
    return out;
  }

  static List<Map<String, String>> _text(Object? value, String name, int max) {
    if (value == null) return [field(name, 'required')];
    if (value is! String) return [field(name, 'type')];
    if (value.trim().isEmpty || value.length > max) return [field(name, 'length')];
    if (hasControl(value)) return [field(name, 'format')];
    return const [];
  }

  /// Escapa `\`, `%` e `_` para a busca `ILIKE … ESCAPE '\'` (curingas viram texto comum).
  static String escapeLike(String value) =>
      value.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
}
