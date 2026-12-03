import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contrato, regra de compatibilidade (FR-008): o app ignora campos desconhecidos.
void main() {
  test('Product com campo novo é lido sem erro', () {
    final p = Product.fromJson({
      'id': 'p_1',
      'name': 'Caffe Mocha',
      'subtitle': 'Espuma cremosa',
      'description': 'x',
      'categoryId': 'latte',
      'rating': 4.8,
      'reviewCount': 3,
      'imageUrl': null,
      'sizes': [
        {'code': 'M', 'price': 14.90, 'ml': 300},
      ],
      'features': ['fast_delivery'],
      'isAvailable': true,
      'bean': {'origin': 'Cerrado Mineiro'},
    });
    expect(p.name, 'Caffe Mocha');
    expect(p.displayPrice, 14.90);
  });

  test('User com campo e papel novos é lido sem erro', () {
    final u = User.fromJson({
      'id': 'u_1',
      'name': 'Ana Souza',
      'email': 'ana@coffee.dev',
      'username': 'ana',
      'role': 'papel_que_ainda_nao_existe',
      'avatarUrl': null,
      'memberSince': '2026-03-14T10:00:00Z',
      'address': null,
      'phone': '(63) 90000-0000',
    });
    expect(u.username, 'ana');
    expect(u.role, UserRole.cliente);
  });

  test('Order com campo novo é lido sem erro', () {
    final o = Order.fromJson({
      'id': 'ord_1001',
      'userId': 'u_1',
      'status': 'placed',
      'deliveryType': 'pick_up',
      'address': null,
      'paymentMethod': 'credit',
      'items': [
        {'productId': 'p_1', 'name': 'Americano', 'size': 'S', 'quantity': 1, 'unitPrice': 7.90, 'note': 'x'},
      ],
      'summary': {
        'subtotal': 7.90,
        'deliveryFeeOriginal': 0,
        'deliveryFee': 0,
        'discount': 0,
        'discountLabel': null,
        'total': 7.90,
        'coupon': null,
      },
      'createdAt': '2026-12-02T14:30:00Z',
      'estimatedMinutes': 10,
      'courier': null,
      'receiptUrl': '/receipts/1',
    });
    expect(o.paymentMethod, PaymentMethod.credit);
    expect(o.summary.total, 7.90);
    expect(o.items.single.name, 'Americano');
  });
}
