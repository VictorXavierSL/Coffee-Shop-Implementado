import '../models/models.dart';

/// Validação central do simulador, com as regras do contrato 1.0.0
/// (spec 001, data-model.md e research R8 — portão de segurança de texto 1.5.0).
///
/// Cada função devolve a lista de problemas `{ field, rule }`; lista vazia = válido.
/// Tipo errado nunca vira exceção: vira um problema com `rule: type`.
abstract final class MockValidation {
  static final id = RegExp(r'^[a-z0-9_]{1,40}$');
  static final idempotencyKey = RegExp(r'^[A-Za-z0-9_-]{16,64}$');
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  static const sizes = {'S', 'M', 'L'};
  static const deliveryTypes = {'deliver', 'pick_up'};
  static const maxQueryLength = 60;

  static Json field(String name, String rule) => {'field': name, 'rule': rule};

  static bool hasControl(String value) => _control.hasMatch(value);

  /// Remove caracteres de controle (usado na busca).
  static String stripControl(String value) => value.replaceAll(_control, '');

  /// `POST /auth/login`
  static List<Json> login(Json body) {
    final out = <Json>[];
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
  static List<Json> productQuery(Map<String, String> query) {
    final out = <Json>[];
    final categoryId = query['categoryId'];
    if (categoryId != null && !id.hasMatch(categoryId)) out.add(field('categoryId', 'format'));
    final q = query['q'];
    if (q != null && q.length > maxQueryLength) out.add(field('q', 'length'));
    return out;
  }

  /// Id de caminho (`/products/{id}`, `/orders/{id}`).
  static List<Json> pathId(String value) => id.hasMatch(value) ? const [] : [field('id', 'format')];

  /// Corpo de `POST /orders/quote` e `POST /orders` (sem a regra de itens vazios,
  /// que vira `400 empty_cart`). [order] liga as regras de `paymentMethod` e `address`.
  static List<Json> orderBody(Json body, {required bool order}) {
    final out = <Json>[];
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
      if (items.length > 30) out.add(field('items', 'maxItems'));
      for (var i = 0; i < items.length && i < 30; i++) {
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

  static List<Json> _text(Object? value, String name, int max) {
    if (value == null) return [field(name, 'required')];
    if (value is! String) return [field(name, 'type')];
    if (value.trim().isEmpty || value.length > max) return [field(name, 'length')];
    if (hasControl(value)) return [field(name, 'format')];
    return const [];
  }

  // ------------------------------------------------------------------- onda 4 (007)

  static final cvv = RegExp(r'^[0-9]{3,4}$');

  /// Quantidade de uma linha do carrinho (1 a 20).
  static List<Json> quantity(Object? value, [String name = 'quantity']) {
    if (value == null) return [field(name, 'required')];
    if (value is! int) return [field(name, 'type')];
    if (value < 1 || value > 20) return [field(name, 'range')];
    return const [];
  }

  /// `POST /me/cart/items`: `productId`, `size`, `quantity`.
  static List<Json> cartItem(Json body) {
    final out = <Json>[];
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
  static List<Json> orderPayment(Json body) {
    final out = <Json>[];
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
}
