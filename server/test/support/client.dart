import 'package:api_contract/api_contract.dart';
import 'package:shelf/shelf.dart';

import 'test_db.dart';

/// Atalho para chamar o handler nos testes de integração.
class TestClient {
  TestClient(Handler handler) : _call = handlerCaller(handler);
  final ContractCaller _call;

  Future<ContractResponse> get(String path, {String? token, Map<String, String> query = const {}}) =>
      _call(ContractRequest(method: 'GET', path: path, query: query, headers: _auth(token)));

  Future<ContractResponse> post(String path, {Map<String, dynamic>? body, String? token, Map<String, String> headers = const {}}) =>
      _call(ContractRequest(method: 'POST', path: path, body: body, headers: {...headers, ..._auth(token)}));

  Future<ContractResponse> put(String path, {String? token}) =>
      _call(ContractRequest(method: 'PUT', path: path, headers: _auth(token)));

  Future<String> login([String email = demoEmail, String password = demoPassword]) async {
    final r = await post('/auth/login', body: {'email': email, 'password': password});
    if (r.statusCode != 200) throw StateError('login falhou: ${r.statusCode} ${r.body}');
    return r.body!['token'] as String;
  }

  static Map<String, String> _auth(String? token) => token == null ? const {} : {'Authorization': 'Bearer $token'};
}

String errorCode(ContractResponse r) => ((r.body?['error'] as Map?)?['code'] ?? '') as String;

Map<String, dynamic> deliverBody({String product = 'p_caffe_mocha', int quantity = 1, String line = 'Quadra 104 Norte, Palmas-TO'}) => {
      'deliveryType': 'deliver',
      'paymentMethod': 'pix',
      'address': {'title': 'Casa', 'line': line},
      'items': [
        {'productId': product, 'size': 'M', 'quantity': quantity},
      ],
    };
