/// Validação central do servidor, **antes** do banco (001 research R8 — portão 1.5.0).
///
/// Cada função devolve a lista de problemas `{ field, rule }`; lista vazia = válido.
/// Tipo errado nunca vira exceção: vira um problema com `rule: type`.
abstract final class Validator {
  static final id = RegExp(r'^[a-z0-9_]{1,40}$');
  static final idempotencyKey = RegExp(r'^[A-Za-z0-9_-]{16,64}$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  static const sizes = {'S', 'M', 'L'};
  static const deliveryTypes = {'deliver', 'pick_up'};
  static const paymentMethods = {'pix', 'credit', 'debit'};
  static const maxQueryLength = 60;
  static const maxItems = 30;

  static Map<String, String> field(String name, String rule) => {'field': name, 'rule': rule};

  static bool hasControl(String value) => _control.hasMatch(value);

  static String stripControl(String value) => value.replaceAll(_control, '');

  /// E-mail normalizado: sem espaços nas pontas e minúsculo.
  static String normalizeEmail(String email) => email.trim().toLowerCase();

  /// `POST /auth/login`
  static List<Map<String, String>> login(Map<String, dynamic> body) {
    final out = <Map<String, String>>[];
    final email = body['email'];
    final password = body['password'];
    if (email == null) {
      out.add(field('email', 'required'));
    } else if (email is! String) {
      out.add(field('email', 'type'));
    } else {
      final e = email.trim();
      if (e.length < 3 || e.length > 254) {
        out.add(field('email', 'length'));
      } else if (hasControl(e) || !_email.hasMatch(e)) {
        out.add(field('email', 'format'));
      }
    }
    if (password == null) {
      out.add(field('password', 'required'));
    } else if (password is! String) {
      out.add(field('password', 'type'));
    } else if (password.length < 6 || password.length > 128) {
      out.add(field('password', 'length'));
    }
    for (final key in body.keys) {
      if (key != 'email' && key != 'password') out.add(field(key, 'unknown'));
    }
    return out;
  }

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
