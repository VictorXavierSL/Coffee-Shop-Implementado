import 'dart:convert';

import '../models/models.dart';
import 'api_client.dart';
import 'mock_database.dart';

/// Comprovante e NFC-e no simulador (018): a nota nasce emitida na aprovação e os arquivos são
/// bytes mínimos válidos (`%PDF-` e um XML pequeno), só para o app. O conteúdo completo é testado
/// contra o servidor.
class MockDocuments {
  MockDocuments(this._db);
  final MockDatabase _db;
  int _number = 0;

  void reset() => _number = 0;

  static const _unpaid = {'awaiting_payment', 'not_paid'};

  static bool paid(Json order) => !_unpaid.contains(order['status']);

  /// Emite a nota do pedido aprovado (uma por pedido).
  void ensure(Json order) {
    if (!paid(order) || order['invoice'] != null) return;
    if (order['status'] == 'cancelled') return;
    final number = ++_number;
    final at = _db.now().toUtc();
    final yymm = '${(at.year % 100).toString().padLeft(2, '0')}${at.month.toString().padLeft(2, '0')}';
    final base = '17${yymm}9999999900019165001${number.toString().padLeft(9, '0')}1${(number * 7919 % 100000000).toString().padLeft(8, '0')}';
    order['invoice'] = {
      'status': 'issued',
      'number': number,
      'series': 1,
      'accessKey': '$base${mod11(base)}',
      'issuedAt': at.toIso8601String(),
      'cancelledAt': null,
    };
    _db.notifications.emit(order, 'invoice_issued'); // 020
  }

  void cancel(Json order) {
    final nf = order['invoice'] as Json?;
    if (nf == null || nf['status'] == 'cancelled') return;
    nf['status'] = 'cancelled';
    nf['cancelledAt'] = _db.now().toUtc().toIso8601String();
  }

  static int mod11(String base) {
    var sum = 0;
    var weight = 2;
    for (var i = base.length - 1; i >= 0; i--) {
      sum += int.parse(base[i]) * weight;
      weight = weight == 9 ? 2 : weight + 1;
    }
    final rest = sum % 11;
    return rest < 2 ? 0 : 11 - rest;
  }

  static ApiResponse _error(int status, String code, String message) => ApiResponse(status, {
        'error': {'code': code, 'message': message},
      });

  static ApiResponse _file(List<int> bytes, String type, String name) => ApiResponse(
        200,
        null,
        {'content-type': type, 'content-disposition': 'attachment; filename="$name"', 'cache-control': 'no-store'},
        bytes,
      );

  String _xmlText(Object? v) => '$v'
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  ApiResponse receipt(Json order) {
    if (!paid(order)) {
      return _error(409, 'receipt_not_available', 'O comprovante fica disponível depois que o pagamento é aprovado.');
    }
    final cancelled = order['status'] == 'cancelled' ? ' PEDIDO CANCELADO' : '';
    return _file(latin1.encode('%PDF-1.4\n% Comprovante ${order['id']} (demonstração)$cancelled\n%%EOF\n'),
        'application/pdf', 'comprovante-${order['id']}.pdf');
  }

  ApiResponse invoice(Json order) {
    ensure(order);
    if (!paid(order) || order['invoice'] == null) {
      return _error(409, 'receipt_not_available', 'O comprovante fica disponível depois que o pagamento é aprovado.');
    }
    return ApiResponse(200, order['invoice']);
  }

  ApiResponse invoiceFile(Json order, {required bool pdf, String customerName = ''}) {
    ensure(order);
    final nf = order['invoice'] as Json?;
    if (nf == null) return _error(409, 'invoice_not_ready', 'A nota fiscal ainda está sendo emitida. Tente de novo em instantes.');
    final key = nf['accessKey'] as String;
    if (pdf) {
      final cancelled = nf['status'] == 'cancelled' ? ' NOTA CANCELADA' : '';
      return _file(latin1.encode('%PDF-1.4\n% DANFE NFC-e $key SEM VALOR FISCAL$cancelled\n%%EOF\n'), 'application/pdf',
          'nfce-$key.pdf');
    }
    final xml = '<?xml version="1.0" encoding="UTF-8"?>\n<nfeProc versao="4.00"><NFe><infNFe Id="NFe$key">'
        '<ide><mod>65</mod><nNF>${nf['number']}</nNF><tpAmb>2</tpAmb></ide><dest><xNome>${_xmlText(customerName)}</xNome></dest>'
        '<infAdic><infCpl>SEM VALOR FISCAL — DOCUMENTO DE DEMONSTRAÇÃO</infCpl></infAdic></infNFe></NFe></nfeProc>\n';
    return _file(utf8.encode(xml), 'application/xml', 'nfce-$key.xml');
  }
}
