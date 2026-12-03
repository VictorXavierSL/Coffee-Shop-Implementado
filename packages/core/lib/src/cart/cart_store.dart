import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';

/// Carrinho compartilhado entre Home, Catálogo, Busca, Favoritos, Detalhes, painel e Pedido.
///
/// Observer (`ChangeNotifier`). Desde a 007 (D-A) o carrinho mora na conta, no servidor: com
/// [repository], cada mudança vai ao servidor e o store só **espelha a última resposta** (o app
/// nunca calcula preço). Sem repositório (testes antigos), fica só em memória, com o preço do
/// produto e a taxa de entrega da demonstração.
class CartStore extends ChangeNotifier {
  CartStore({CartRepository? repository}) : _repository = repository;

  final CartRepository? _repository;

  Cart _cart = _empty(DeliveryType.deliver);

  /// Produtos vistos neste aparelho (modo local: o preço vem daqui).
  final Map<String, Product> _products = {};
  var _localSeq = 0;

  Cart get cart => _cart;
  List<CartLine> get lines => _cart.lines;
  bool get isEmpty => _cart.isEmpty;

  /// Unidades no carrinho (o número da sacola).
  int get count => _cart.count;
  double get subtotal => _cart.summary.subtotal;

  /// Recarrega do servidor (abrir o painel, a sacola ou voltar de outra tela).
  Future<Cart> refresh({DeliveryType? deliveryType}) async {
    final repository = _repository;
    final type = deliveryType ?? _cart.deliveryType;
    if (repository == null) return _setLocal(_localLines(), type);
    return apply(await repository.get(deliveryType: type));
  }

  /// Inclui o café (soma na mesma linha se for o mesmo tamanho). Devolve `null` quando deu
  /// certo ou a mensagem do erro (ex.: "Cada item pode ter no máximo 20 unidades.").
  /// [customization] (023): o servidor valida, calcula o preço e soma só linhas iguais.
  Future<String?> add(Product product, {String sizeCode = 'M', int quantity = 1, Customization? customization}) async {
    _products[product.id] = product;
    final repository = _repository;
    if (repository != null && customization != null) {
      return _guard(
          () => repository.add(product.id, size: sizeCode, quantity: quantity, customization: customization));
    }
    if (repository == null) {
      final lines = _localLines();
      final i = lines.indexWhere((l) => l.productId == product.id && l.size == sizeCode);
      if (i >= 0) {
        if (lines[i].quantity + quantity > 20) return 'Cada item pode ter no máximo 20 unidades.';
        lines[i] = _line(lines[i].lineId, product, sizeCode, lines[i].quantity + quantity);
      } else {
        lines.add(_line('local_${++_localSeq}', product, sizeCode, quantity));
      }
      _setLocal(lines, _cart.deliveryType);
      return null;
    }
    return _guard(() => repository.add(product.id, size: sizeCode, quantity: quantity));
  }

  /// Muda a quantidade; 0 tira a linha. Devolve `null` ou a mensagem do erro.
  Future<String?> setQuantity(String lineId, int quantity) async {
    if (quantity <= 0) return remove(lineId);
    final repository = _repository;
    if (repository == null) {
      final lines = _localLines();
      final i = lines.indexWhere((l) => l.lineId == lineId);
      if (i < 0) return null;
      final product = _products[lines[i].productId]!;
      lines[i] = _line(lineId, product, lines[i].size, quantity.clamp(1, 20));
      _setLocal(lines, _cart.deliveryType);
      return null;
    }
    return _guard(() => repository.update(lineId, quantity));
  }

  Future<String?> increment(String lineId) {
    final line = lines.where((l) => l.lineId == lineId).firstOrNull;
    if (line == null) return Future.value();
    if (line.quantity >= 20) return Future.value('Cada item pode ter no máximo 20 unidades.');
    return setQuantity(lineId, line.quantity + 1);
  }

  /// Diminui 1; ao chegar a zero o item sai do carrinho.
  Future<String?> decrement(String lineId) {
    final line = lines.where((l) => l.lineId == lineId).firstOrNull;
    if (line == null) return Future.value();
    return setQuantity(lineId, line.quantity - 1);
  }

  /// "Salvar alterações" do modo edição (023): `PUT /me/cart/items/{lineId}`. Sem servidor (modo
  /// local), só troca tamanho e quantidade.
  Future<String?> edit(String lineId, {required String sizeCode, required int quantity, required Customization customization}) async {
    final repository = _repository;
    if (repository == null) {
      final lines = _localLines();
      final i = lines.indexWhere((l) => l.lineId == lineId);
      final product = i < 0 ? null : _products[lines[i].productId];
      if (product == null) return null;
      lines[i] = _line(lineId, product, sizeCode, quantity);
      _setLocal(lines, _cart.deliveryType);
      return null;
    }
    return _guard(() => repository.edit(lineId, size: sizeCode, quantity: quantity, customization: customization));
  }

  Future<String?> remove(String lineId) async {
    final repository = _repository;
    if (repository == null) {
      _setLocal(_localLines()..removeWhere((l) => l.lineId == lineId), _cart.deliveryType);
      return null;
    }
    return _guard(() => repository.remove(lineId));
  }

  /// Passa a mostrar [cart] (resposta do servidor, ex.: `409 total_changed`).
  Cart apply(Cart cart) {
    _cart = cart;
    notifyListeners();
    return cart;
  }

  /// Logout ou pedido aprovado: esquece o espelho (o servidor é quem guarda).
  void clear() {
    _cart = _empty(_cart.deliveryType);
    notifyListeners();
  }

  Future<String?> _guard(Future<Cart> Function() call) async {
    try {
      apply(await call());
      return null;
    } on ApiException catch (e) {
      // Linha que já saiu (outra aba ou aparelho): relê o carrinho.
      if (e.code == 'cart_line_not_found') await refresh().catchError((Object _) => _cart);
      return e.message;
    }
  }

  // ------------------------------------------------------------- modo local

  List<CartLine> _localLines() => [..._cart.lines];

  static CartLine _line(String id, Product p, String size, int quantity) {
    final unit = p.priceFor(size);
    return CartLine(
      lineId: id,
      productId: p.id,
      name: p.name,
      imageUrl: p.imageUrl,
      size: size,
      quantity: quantity,
      unitPrice: unit,
      lineTotal: ((unit * 100).round() * quantity) / 100,
      isAvailable: p.isAvailable,
    );
  }

  Cart _setLocal(List<CartLine> lines, DeliveryType type) {
    final subtotalCents = lines.fold<int>(0, (a, l) => a + (l.lineTotal * 100).round());
    final delivery = type == DeliveryType.deliver;
    return apply(Cart(
      lines: lines,
      count: lines.fold(0, (a, l) => a + l.quantity),
      deliveryType: type,
      summary: PriceSummary(
        subtotal: subtotalCents / 100,
        deliveryFee: delivery ? 5 : 0,
        deliveryFeeOriginal: delivery ? 7 : 0,
        discount: delivery ? 2 : 0,
        discountLabel: delivery ? '1 desconto aplicado' : null,
        total: (subtotalCents + (delivery ? 500 : 0)) / 100,
      ),
    ));
  }

  static Cart _empty(DeliveryType type) => Cart(
        lines: const [],
        count: 0,
        deliveryType: type,
        summary: const PriceSummary(subtotal: 0, deliveryFee: 0, deliveryFeeOriginal: 0, discount: 0, total: 0),
      );
}
