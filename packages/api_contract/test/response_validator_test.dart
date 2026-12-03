import 'package:api_contract/api_contract.dart';
import 'package:test/test.dart';

void main() {
  final contract = ContractDocument.locate();
  final validator = ResponseValidator(contract);

  Map<String, Object?> product() => {
        'id': 'p_caffe_mocha',
        'name': 'Caffe Mocha',
        'subtitle': 'Espuma cremosa',
        'description': 'Espresso com chocolate.',
        'categoryId': 'latte',
        'rating': 4.8,
        'reviewCount': 230,
        'imageUrl': null,
        'sizes': [
          {'code': 'S', 'price': 12.90},
          {'code': 'M', 'price': 14.90},
        ],
        'features': ['fast_delivery'],
        'isAvailable': true,
      };

  Map<String, Object?> summary() => {
        'subtotal': 14.90,
        'deliveryFeeOriginal': 7.00,
        'deliveryFee': 5.00,
        'discount': 2.00,
        'discountLabel': '1 desconto aplicado',
        'total': 19.90,
      };

  test('contrato carrega na versão 1.1.0 com as 29 operações (13 da 1.0.0 + 16 da onda 2)', () {
    expect(contract.version, '1.1.0');
    expect(contract.operations, hasLength(29));
  });

  test('rotas simuladas têm x-simulated e "Simulado" no resumo', () {
    final demo = contract.operations.where((o) => o.pathTemplate.startsWith('/demo/'));
    expect(demo, hasLength(4));
    for (final op in demo) {
      expect(op.isSimulated, isTrue, reason: op.label);
      expect(op.raw['summary'].toString(), startsWith('Simulado'), reason: op.label);
    }
  });

  test('acha rota fixa antes da rota com parâmetro e aceita /v1', () {
    expect(contract.find('POST', '/v1/orders/quote')!.pathTemplate, '/orders/quote');
    expect(contract.find('GET', '/orders/ord_1001')!.pathTemplate, '/orders/{id}');
    expect(contract.find('GET', '/products?q=mocha')!.pathTemplate, '/products');
  });

  group('aceita os exemplos do contrato', () {
    test('produto', () {
      expect(validator.validate(method: 'GET', path: '/products/p_caffe_mocha', status: 200, body: product()),
          isEmpty);
    });

    test('resumo de valores', () {
      expect(validator.validate(method: 'POST', path: '/orders/quote', status: 200, body: summary()), isEmpty);
    });

    test('erro no envelope com details', () {
      final body = {
        'error': {
          'code': 'validation_error',
          'message': 'Dados inválidos.',
          'details': {
            'fields': [
              {'field': 'email', 'rule': 'format'},
            ],
          },
        },
      };
      expect(validator.validate(method: 'POST', path: '/auth/login', status: 400, body: body), isEmpty);
    });

    test('204 sem corpo', () {
      expect(validator.validate(method: 'POST', path: '/auth/logout', status: 204), isEmpty);
    });

    test('campo desconhecido a mais é aceito', () {
      expect(
        validator.validate(
            method: 'GET', path: '/products/p_x', status: 200, body: {...product(), 'novo': 1}),
        isEmpty,
      );
    });
  });

  group('acusa divergências', () {
    test('tipo errado mostra rota, campo e diferença', () {
      final problems = validator.validate(
          method: 'POST', path: '/orders/quote', status: 200, body: {...summary(), 'deliveryFee': '5,00'});
      expect(problems, ['POST /orders/quote · deliveryFee · esperado number, veio string']);
    });

    test('campo obrigatório ausente', () {
      final body = product()..remove('isAvailable');
      expect(validator.validate(method: 'GET', path: '/products/p_x', status: 200, body: body),
          contains(contains('isAvailable · esperado campo obrigatório')));
    });

    test('enum inválido', () {
      final body = product()
        ..['sizes'] = [
          {'code': 'XL', 'price': 1.0},
        ];
      expect(validator.validate(method: 'GET', path: '/products/p_x', status: 200, body: body),
          contains(contains('sizes[0].code · esperado um de S|M|L')));
    });

    test('null onde não é permitido', () {
      final body = {...summary(), 'total': null};
      expect(validator.validate(method: 'POST', path: '/orders/quote', status: 200, body: body),
          ['POST /orders/quote · total · esperado number, veio null']);
    });

    test('dinheiro com mais de 2 casas', () {
      final body = {...summary(), 'total': 19.905};
      expect(validator.validate(method: 'POST', path: '/orders/quote', status: 200, body: body),
          contains(contains('total · esperado múltiplo de 0.01')));
    });

    test('data fora do formato UTC', () {
      final body = {
        'status': 'ok',
        'database': 'ok',
        'contractVersion': '1.0.0',
        'serverVersion': '1.0.0',
        'time': '02/12/2026 10:00',
      };
      expect(validator.validate(method: 'GET', path: '/health', status: 200, body: body),
          contains(contains('time · esperado date-time')));
    });

    test('status não previsto para a rota', () {
      expect(validator.validate(method: 'GET', path: '/me', status: 500, body: const {}),
          [contains('GET /me · (status) · esperado')]);
    });

    test('rota inexistente', () {
      expect(validator.validate(method: 'DELETE', path: '/products', status: 200),
          [contains('rota inexistente')]);
    });

    test('envelope de erro sem code', () {
      final body = {
        'error': {'message': 'x'},
      };
      expect(validator.validate(method: 'GET', path: '/me', status: 401, body: body),
          [contains('error.code · esperado campo obrigatório')]);
    });
  });
}
