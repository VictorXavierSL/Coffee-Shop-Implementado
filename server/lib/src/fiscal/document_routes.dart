import 'dart:convert';
import 'dart:typed_data';

import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart';
import '../validation/validator.dart';
import 'access_key.dart';
import 'document_data.dart';
import 'invoice_service.dart';
import 'nfce_xml.dart';
import 'pdf_documents.dart';
import 'xml_text.dart';

/// Comprovante e NFC-e (018 R7): gerados na hora a partir do pedido do momento da compra; só o
/// dono; nome do arquivo do servidor; `Cache-Control: no-store`.
class DocumentRoutes {
  DocumentRoutes(this.ctx);
  final AppContext ctx;

  static Response _notFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');
  static Response _noReceipt() =>
      apiError(409, 'receipt_not_available', 'O comprovante fica disponível depois que o pagamento é aprovado.');
  static Response _notReady() =>
      apiError(409, 'invoice_not_ready', 'A nota fiscal ainda está sendo emitida. Tente de novo em instantes.');

  /// URL do QR: a página de demonstração deste servidor, nunca a SEFAZ (R4).
  String qrUrl(Request request, String key) {
    final base = request.requestedUri.replace(path: '/v1/demo/nfce', query: 'chave=$key');
    return base.toString();
  }

  /// O pedido do dono com o que os arquivos precisam (`null` = não existe ou é de outra conta).
  Future<DocumentData?> _load(Request request, String id, {bool ensureInvoice = false}) async {
    if (ensureInvoice) await InvoiceService.ensure(ctx, id);
    final order = await OrderRoutes.orderJson(ctx.db.query, id, ownerId: request.userId, now: ctx.now().toUtc());
    if (order == null) return null;
    final user = await ctx.db.query('SELECT name FROM users WHERE id = @id', {'id': request.userId});
    final settings = await ctx.db.query("SELECT key, value FROM settings WHERE key LIKE 'fiscal_%' OR key = 'store_name'");
    final nf = await ctx.db.query('SELECT protocol FROM invoices WHERE order_id = @id', {'id': id});
    return DocumentData(
      order: order,
      customerName: user.isEmpty ? '' : user.first[0] as String,
      fiscal: {for (final r in settings) r[0] as String: r[1] as String},
      protocol: nf.isEmpty ? null : nf.first[0] as String?,
    );
  }

  static bool _paid(DocumentData d) => !InvoiceService.unpaid.contains(d.order['status']);

  static Response _file(Uint8List bytes, String type, String name) => Response.ok(bytes, headers: {
        'content-type': type,
        'content-disposition': 'attachment; filename="$name"',
        'cache-control': 'no-store',
      });

  Future<Response> _guard(String id, Future<Response> Function() action) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    return action();
  }

  /// `GET /orders/{id}/receipt` — comprovante em PDF.
  Future<Response> receipt(Request request, String id) => _guard(id, () async {
        final d = await _load(request, id);
        if (d == null) return _notFound();
        if (!_paid(d)) return _noReceipt();
        return _file(PdfDocuments.receipt(d), 'application/pdf', 'comprovante-$id.pdf');
      });

  /// `GET /orders/{id}/invoice` — situação da nota.
  Future<Response> invoice(Request request, String id) => _guard(id, () async {
        final d = await _load(request, id, ensureInvoice: true);
        if (d == null) return _notFound();
        if (!_paid(d) || d.invoice == null) return _noReceipt();
        return jsonOk(d.invoice!, headers: const {'cache-control': 'no-store'});
      });

  Future<Response> _invoiceFile(Request request, String id, bool pdf) => _guard(id, () async {
        final d = await _load(request, id, ensureInvoice: true);
        if (d == null) return _notFound();
        final key = d.invoice?['accessKey'] as String?;
        if (key == null) return _notReady();
        final url = qrUrl(request, key);
        return pdf
            ? _file(PdfDocuments.danfe(d, qrUrl: url), 'application/pdf', 'nfce-$key.pdf')
            : _file(Uint8List.fromList(utf8.encode(NfceXml.build(d, qrUrl: url))), 'application/xml', 'nfce-$key.xml');
      });

  /// `GET /orders/{id}/invoice/pdf` — DANFE NFC-e.
  Future<Response> invoicePdf(Request request, String id) => _invoiceFile(request, id, true);

  /// `GET /orders/{id}/invoice/xml` — XML da nota.
  Future<Response> invoiceXml(Request request, String id) => _invoiceFile(request, id, false);

  /// `GET /demo/nfce?chave=` — **Simulado**: página do QR, "Documento de demonstração, sem valor fiscal".
  Future<Response> nfcePage(Request request) async {
    final key = request.url.queryParameters['chave'] ?? '';
    if (!AccessKey.isValid(key)) return apiError(404, 'not_found', 'Documento não encontrado.');
    final r = await ctx.db.query('SELECT number, series, status FROM invoices WHERE access_key = @k', {'k': key});
    if (r.isEmpty) return apiError(404, 'not_found', 'Documento não encontrado.');
    final status = r.first[2] == 'cancelled' ? 'Cancelada' : 'Autorizada';
    final html = '<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>NFC-e de demonstração</title></head>'
        '<body><h1>Documento de demonstração, sem valor fiscal</h1>'
        '<p>NFC-e nº ${r.first[0]}, série ${r.first[1]} (${XmlText.escape(status)}).</p>'
        '<p>Chave de acesso: ${XmlText.escape(key)}</p>'
        '<p>Esta página substitui a consulta da SEFAZ no projeto de estudo Coffee Shop.</p></body></html>';
    return Response.ok(html, headers: {'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store'});
  }
}
