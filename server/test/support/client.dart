import 'package:api_contract/api_contract.dart';
import 'package:shelf/shelf.dart';

import 'test_db.dart';

/// Atalho para chamar o handler nos testes de integração.
class TestClient {
  TestClient(Handler handler, {String ip = '127.0.0.1'}) : _call = handlerCaller(handler, ip: ip);
  final ContractCaller _call;

  Future<ContractResponse> get(String path, {String? token, Map<String, String> query = const {}}) =>
      _call(ContractRequest(method: 'GET', path: path, query: query, headers: _auth(token)));

  Future<ContractResponse> post(String path, {Map<String, dynamic>? body, String? token, Map<String, String> headers = const {}}) =>
      _call(ContractRequest(method: 'POST', path: path, body: body, headers: {...headers, ..._auth(token)}));

  Future<ContractResponse> put(String path, {String? token, Map<String, dynamic>? body}) =>
      _call(ContractRequest(method: 'PUT', path: path, body: body, headers: _auth(token)));

  Future<ContractResponse> putBytes(String path, List<int> bytes, {String? token, String contentType = 'image/png'}) =>
      _call(ContractRequest(
          method: 'PUT', path: path, rawBody: bytes, headers: {'content-type': contentType, ..._auth(token)}));

  Future<ContractResponse> patch(String path, {String? token, Map<String, dynamic>? body}) =>
      _call(ContractRequest(method: 'PATCH', path: path, body: body, headers: _auth(token)));

  Future<ContractResponse> delete(String path, {String? token}) =>
      _call(ContractRequest(method: 'DELETE', path: path, headers: _auth(token)));

  Future<String> login([String email = demoEmail, String password = demoPassword]) async {
    final r = await post('/auth/login', body: {'email': email, 'password': password});
    if (r.statusCode != 200) throw StateError('login falhou: ${r.statusCode} ${r.body}');
    return r.body!['token'] as String;
  }

  static Map<String, String> _auth(String? token) => token == null ? const {} : {'Authorization': 'Bearer $token'};
}

String errorCode(ContractResponse r) => ((r.body?['error'] as Map?)?['code'] ?? '') as String;

/// Valor do cookie `cs_remember` no `Set-Cookie` da resposta.
String? rememberCookie(ContractResponse r) {
  final c = r.headers['set-cookie'];
  if (c == null) return null;
  final m = RegExp(r'cs_remember=([^;]*)').firstMatch(c);
  return m == null || m.group(1)!.isEmpty ? null : m.group(1);
}

Map<String, dynamic> deliverBody({String product = 'p_caffe_mocha', int quantity = 1, String line = 'Quadra 104 Norte, Palmas-TO'}) => {
      'deliveryType': 'deliver',
      'paymentMethod': 'pix',
      'address': {'title': 'Casa', 'line': line},
      'items': [
        {'productId': product, 'size': 'M', 'quantity': quantity},
      ],
    };
