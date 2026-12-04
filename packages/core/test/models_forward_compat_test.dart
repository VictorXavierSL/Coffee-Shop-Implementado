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

  group('onda 4 (1.3.0, 007)', () {
    Map<String, dynamic> summary() => {
          'subtotal': 14.9,
          'deliveryFeeOriginal': 7.0,
          'deliveryFee': 5.0,
          'discount': 2.0,
          'discountLabel': '1 desconto aplicado',
          'total': 19.9,
        };

    test('Cart: linhas, número da sacola, avisos e campos novos ignorados', () {
      final cart = Cart.fromJson({
        'lines': [
          {
            'lineId': 'cl_1',
            'productId': 'p_caffe_mocha',
            'name': 'Caffe Mocha',
            'imageUrl': null,
            'size': 'M',
            'quantity': 1,
            'unitPrice': 14.9,
            'lineTotal': 14.9,
            'isAvailable': false,
            'customization': {'extras': []},
          },
        ],
        'count': 1,
        'deliveryType': 'pick_up',
        'summary': summary(),
        'notices': [
          {'code': 'coupon_removed', 'message': 'O cupom saiu.'},
        ],
        'coupon': null,
      });
      expect(cart.count, 1);
      expect(cart.deliveryType, DeliveryType.pickUp);
      expect(cart.hasUnavailable, isTrue);
      expect(cart.notices.single.code, 'coupon_removed');
    });

    test('SavedCard mascarado e bandeira desconhecida vira "Cartão"', () {
      final card = SavedCard.fromJson({
        'id': 'card_ana',
        'brand': 'amex',
        'last4': '4242',
        'holderName': 'ANA SOUZA',
        'expiryMonth': 3,
        'expiryYear': 2030,
      });
      expect(card.brand, CardBrand.other);
      expect(card.label, 'Cartão •••• 4242');
      expect(card.expiry, '03/30');
    });

    test('status desconhecido vira not_paid; payment desconhecido nunca parece pago', () {
      expect(OrderStatus.fromApi('awaiting_pix'), OrderStatus.notPaid);
      expect(OrderStatus.notPaid.isConfirmed, isFalse);
      expect(OrderStatus.awaitingPayment.completedSteps, 0);
      expect(OrderStatus.delivered.completedSteps, 4);
      expect(PaymentStatus.fromApi('chargeback'), PaymentStatus.declined);
    });

    test('Order com payment; sem payment (dado antigo) fica null', () {
      Map<String, dynamic> order({Object? payment}) => {
            'id': 'ord_1',
            'status': 'not_paid',
            'deliveryType': 'pick_up',
            'address': null,
            'paymentMethod': 'credit',
            'items': const [],
            'summary': summary(),
            'createdAt': '2026-12-03T10:00:00Z',
            'estimatedMinutes': 5,
            'courier': null,
            if (payment != null) 'payment': payment,
          };
      final paid = Order.fromJson(order(payment: {
        'attemptId': 'pay_1',
        'method': 'credit',
        'status': 'declined',
        'reason': 'Pagamento recusado pelo banco. Tente outra forma de pagamento.',
        'cardBrand': 'visa',
        'cardLast4': '4242',
      }));
      expect(paid.status, OrderStatus.notPaid);
      expect(paid.payment!.status, PaymentStatus.declined);
      expect(paid.payment!.cardLast4, '4242');
      expect(Order.fromJson(order()).payment, isNull);
    });
  });

  group('onda 4 (1.3.0, 015)', () {
    Map<String, dynamic> pix({String status = 'awaiting'}) => {
          'orderId': 'ord_3',
          'status': status,
          'amount': 14.9,
          'code': '00020101...6304ABCD',
          'qr': {
            'size': 2,
            'rows': ['10', '01'],
          },
          'expiresAt': '2026-12-03T10:10:00Z',
          'secondsLeft': 600,
          'isDemo': true,
          'campoNovo': 1,
        };

    test('PixCharge, QrMatrix e status desconhecido vira recusado', () {
      final charge = PixCharge.fromJson(pix());
      expect((charge.status, charge.secondsLeft, charge.amount), (PixStatus.awaiting, 600, 14.9));
      expect((charge.qr.isDark(0, 0), charge.qr.isDark(1, 0), charge.qr.isDark(1, 1)), (true, false, true));
      expect(PixCharge.fromJson(pix(status: 'novo')).status, PixStatus.declined);
      expect(PixStatus.awaiting.isFinal, isFalse);
      expect(PaymentStatus.fromApi('expired'), PaymentStatus.expired);
    });

    test('Cart.pendingPayment presente e ausente', () {
      final cart = Cart.fromJson({
        'lines': const [],
        'count': 0,
        'deliveryType': 'pick_up',
        'summary': {'subtotal': 0, 'deliveryFeeOriginal': 0, 'deliveryFee': 0, 'discount': 0, 'discountLabel': null, 'total': 0},
        'notices': const [],
        'pendingPayment': {'orderId': 'ord_3', 'method': 'pix', 'expiresAt': '2026-12-03T10:10:00Z'},
      });
      expect(cart.pendingPayment!.orderId, 'ord_3');
      expect(Cart.fromJson({...{'summary': {'subtotal': 0, 'deliveryFeeOriginal': 0, 'deliveryFee': 0, 'discount': 0, 'total': 0}}}).pendingPayment, isNull);
    });
  });

  group('onda 5 (1.4.0)', () {
    test('DeliveryMap: retirada sem destino; source desconhecido vira plano B; campo novo ignorado', () {
      final pick = DeliveryMap.fromJson({
        'orderId': 'ord_1',
        'deliveryType': 'pick_up',
        'store': {'lat': -10.1845, 'lng': -48.3336},
        'destination': null,
        'route': null,
        'courier': null,
        'stage': 'preparing',
        'stageLabel': 'Preparação',
        'etaMinutes': null,
        'source': 'satellite',
        'tileUrl': null,
        'attribution': null,
        'novidade': 1,
      });
      expect((pick.destination, pick.route, pick.courierPosition), (null, null, null));
      expect((pick.source, pick.isFallback), (MapSource.fallback, true));
      final deliver = DeliveryMap.fromJson({
        'orderId': 'ord_2',
        'deliveryType': 'deliver',
        'store': {'lat': -10.1845, 'lng': -48.3336},
        'destination': {'lat': -10.1789, 'lng': -48.3276},
        'route': {
          'points': [
            {'lat': -10.1845, 'lng': -48.3336},
            {'lat': -10.1789, 'lng': -48.3276},
          ],
          'distanceMeters': 1200,
          'durationSeconds': 170,
        },
        'courier': {'name': 'Carlos Lima', 'position': {'lat': -10.1845, 'lng': -48.3336}},
        'stage': 'on_the_way',
        'stageLabel': 'Saiu para entrega',
        'etaMinutes': 3,
        'source': 'osm',
        'tileUrl': 'https://t/{z}/{x}/{y}.png',
        'attribution': 'OSM',
      });
      expect((deliver.route!.points.length, deliver.courierName, deliver.isFallback), (2, 'Carlos Lima', false));
    });
  });

  test('017: prévia do cancelamento; carrinho sem a taxa usa 10%; tipo legal novo', () {
    final q = CancellationQuote.fromJson(
        {'allowed': false, 'reason': 'already_out', 'refundAmount': 0, 'retainedDeliveryFee': 5, 'retainedCancellationFee': 0, 'feePercent': 10});
    expect((q.allowed, q.reason), (false, 'already_out'));
    final cart = Cart.fromJson({
      'lines': const [],
      'count': 0,
      'deliveryType': 'deliver',
      'summary': {'subtotal': 0, 'deliveryFeeOriginal': 0, 'deliveryFee': 0, 'discount': 0, 'total': 0},
      'notices': const [],
    });
    expect(cart.cancellationFeePercent, 10);
    expect(LegalType.fromApi('cancellation'), LegalType.cancellation);
  });

  test('018: Invoice lê o contrato; campo desconhecido é ignorado; sem campos vira processando', () {
    final nf = Invoice.fromJson({
      'status': 'issued',
      'number': 7,
      'series': 1,
      'accessKey': '1' * 44,
      'issuedAt': '2026-12-03T10:00:00Z',
      'cancelledAt': null,
      'campoNovo': true,
    });
    expect((nf.status, nf.number, nf.accessKey!.length, nf.issuedAt!.isUtc), ('issued', 7, 44, true));
    final empty = Invoice.fromJson(const {});
    expect((empty.status, empty.number, empty.series), ('processing', null, 1));
  });

  test('020: AppNotification lê o contrato; tela e tipo desconhecidos não quebram', () {
    final n = AppNotification.fromJson({
      'id': 'ntf_1',
      'type': 'pix_expiring',
      'title': 'Seu Pix expira em 2 minutos',
      'body': 'Pedido 1001: pague antes que o código vença.',
      'link': {'screen': 'pix', 'orderId': 'ord_1001'},
      'read': false,
      'createdAt': '2026-12-03T10:00:00Z',
      'novo': 1,
    });
    expect((n.screen, n.orderId, n.read), (NotificationScreen.pix, 'ord_1001', false));
    final odd = AppNotification.fromJson({'id': 'ntf_2', 'type': 'futuro', 'link': {'screen': 'mars', 'orderId': null}});
    expect((odd.screen, odd.title, odd.orderId), (NotificationScreen.unknown, '', null));
    final page = NotificationPage.fromJson({'items': [], 'nextCursor': null});
    expect((page.items.length, page.nextCursor), (0, null));
  });
}
