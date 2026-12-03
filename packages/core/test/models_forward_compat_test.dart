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

  group('onda 2 (005 T015, 021-A T005, 014-A T005)', () {
    final userJson = {
      'id': 'u_1',
      'name': 'Ana Souza',
      'email': 'ana@coffee.dev',
      'role': 'cliente',
      'memberSince': '2026-03-14T10:00:00Z',
    };

    test('User da onda 1 (sem os campos novos) mantém os padrões seguros', () {
      final u = User.fromJson(userJson);
      expect(u.provider, AuthProvider.password);
      expect(u.emailConfirmed, isTrue);
      expect(u.termsAccepted, isTrue, reason: 'ausente = aceito (onda 1)');
      expect(u.hasAddress, isFalse);
      expect(u.username, '');
    });

    test('User 1.1.0 com provedor, aceite pendente e endereço', () {
      final u = User.fromJson({
        ...userJson,
        'provider': 'google',
        'emailConfirmed': false,
        'termsAccepted': false,
        'hasAddress': true,
        'deliveryAddress': {
          'cep': '77001002',
          'street': 'Praça Girassóis',
          'district': 'Plano Diretor Norte',
          'block': 'Quadra 104 Norte',
          'lot': '10',
          'city': 'Palmas',
          'state': 'TO',
          'pointStatus': 'pending',
          'formatted': 'Quadra 104 Norte, Praça Girassóis, Lote 10, Plano Diretor Norte, Palmas-TO',
          'campoNovo': 1,
        },
      });
      expect(u.provider, AuthProvider.google);
      expect((u.emailConfirmed, u.termsAccepted, u.hasAddress), (false, false, true));
      expect(u.deliveryAddress!.cepLabel, '77001-002');
      expect(u.deliveryAddress!.pointConfirmed, isFalse);
    });

    test('provedor desconhecido cai em senha', () {
      expect(AuthProvider.fromApi('facebook'), AuthProvider.password);
      expect(AuthProvider.fromApi(null), AuthProvider.password);
    });

    test('AuthResult com e sem lembrete no corpo', () {
      final base = {'token': 't', 'user': userJson, 'expiresAt': '2026-12-04T12:00:00Z'};
      final web = AuthResult.fromJson(base);
      expect(web.rememberToken, isNull, reason: 'na web o lembrete vem no cookie');
      expect(web.session.user.name, 'Ana Souza');
      final phone = AuthResult.fromJson({...base, 'rememberToken': 'r', 'emailConfirmation': 'auto_approved', 'x': 1});
      expect((phone.rememberToken, phone.emailConfirmation), ('r', 'auto_approved'));
    });

    test('RememberedAccount tolera campos ausentes', () {
      final a = RememberedAccount.fromJson({'name': 'Bia Google', 'provider': 'google', 'novo': true});
      expect((a.initials, a.loginHint, a.sessionActive, a.provider), ('?', '', false, AuthProvider.google));
      final full = RememberedAccount.fromJson(
          {'name': 'Ana Souza', 'initials': 'AS', 'loginHint': 'ana', 'provider': 'password', 'sessionActive': true});
      expect((full.initials, full.loginHint, full.sessionActive), ('AS', 'ana', true));
    });

    test('LegalVersions pelo GET /legal e pelos details do 409/403', () {
      final v = LegalVersions.fromJson({
        'terms': {'version': '1.1', 'effectiveAt': '2026-12-03T00:00:00Z'},
        'privacy': {'version': '1.0'},
        'credits': {'version': '1.0'},
      });
      expect(v.toJson(), {'termsVersion': '1.1', 'privacyVersion': '1.0'});
      expect(LegalVersions.fromDetails({'termsVersion': '1.1', 'privacyVersion': '1.0'})!.terms, '1.1');
      expect(LegalVersions.fromDetails(null), isNull);
      expect(LegalVersions.fromDetails({'termsVersion': 2}), isNull);
    });

    test('LegalDocument: tipo desconhecido cai em termos; resumo opcional', () {
      final d = LegalDocument.fromJson({
        'type': 'outro',
        'version': '1.0',
        'title': 'Termos de Uso',
        'body': 'texto',
        'effectiveAt': '2026-12-01T00:00:00Z',
      });
      expect((d.type, d.changesSummary), (LegalType.terms, null));
    });

    test('DeliveryAddress manda só os campos da pessoa (cidade e UF vêm do CEP)', () {
      const a = DeliveryAddress(
          cep: '77001002', street: 'Rua', district: 'Setor', block: 'Q 1', lot: '2', formatted: '', complement: '');
      expect(a.toRequestJson().keys, unorderedEquals(['cep', 'street', 'district', 'block', 'lot']));
    });

    test('CepResult marca o plano B', () {
      expect(CepResult.fromJson({'cep': '77100000', 'source': 'fallback'}).fromFallback, isTrue);
      expect(CepResult.fromJson({'cep': '77001002', 'source': 'cache', 'street': 'Rua'}).fromFallback, isFalse);
    });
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
