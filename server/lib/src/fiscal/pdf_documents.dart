import 'dart:typed_data';

import 'package:qr/qr.dart';

import 'access_key.dart';
import 'document_data.dart';
import 'simple_pdf.dart';
import 'xml_text.dart';

/// Comprovante e DANFE NFC-e em PDF (018 T012, T013), cupom de 80 mm. Só texto, linhas e o QR
/// desenhado em quadrados; nada ativo no arquivo.
abstract final class PdfDocuments {
  static const notFiscal = 'Este comprovante não é documento fiscal.';

  static String _t(Object? v) => XmlText.clean(v?.toString());

  /// Quebra o texto em linhas de até [max] caracteres.
  static List<String> _wrap(String s, [int max = 44]) {
    final out = <String>[];
    var line = '';
    for (final word in s.split(' ')) {
      if (line.isEmpty) {
        line = word;
      } else if (line.length + 1 + word.length <= max) {
        line = '$line $word';
      } else {
        out.add(line);
        line = word;
      }
    }
    if (line.isNotEmpty) out.add(line);
    return out;
  }

  /// Linhas do documento: (texto, tamanho, negrito, centralizado) ou `null` = separador.
  static Uint8List _render(List<(String, double, bool, bool)?> rows, {List<List<bool>>? qr}) {
    final qrSize = qr == null ? 0.0 : 120.0;
    var height = 24.0 + qrSize;
    for (final r in rows) {
      height += r == null ? 8 : r.$2 + 4;
    }
    final pdf = SimplePdf(height: height);
    var top = 12.0;
    for (final r in rows) {
      if (r == null) {
        pdf.line(top + 3);
        top += 8;
        continue;
      }
      r.$4 ? pdf.centered(top, r.$1, size: r.$2, bold: r.$3) : pdf.text(10, top, r.$1, size: r.$2, bold: r.$3);
      top += r.$2 + 4;
    }
    if (qr != null) {
      final cell = (qrSize - 10) / qr.length;
      final left = (pdf.width - cell * qr.length) / 2;
      for (var y = 0; y < qr.length; y++) {
        for (var x = 0; x < qr.length; x++) {
          if (qr[y][x]) pdf.box(left + x * cell, top + y * cell, cell, cell);
        }
      }
    }
    return pdf.bytes();
  }

  static List<(String, double, bool, bool)?> _items(DocumentData d) => [
        for (final i in d.items) ...[
          for (final l in _wrap('${i['quantity']}x ${_t(i['name'])} ${i['size']}'
              '${i['sizeMl'] == null ? '' : ' (${i['sizeMl']} ml)'}'))
            (l, 8.0, true, false),
          if (i['customizationSummary'] != null)
            for (final l in _wrap(_t(i['customizationSummary']))) ('  $l', 7.0, false, false),
          ('  ${DocumentData.money(i['unitPrice'] as num)} cada · total '
              '${DocumentData.money((i['unitPrice'] as num) * (i['quantity'] as int))}', 7.0, false, false),
        ],
      ];

  static List<(String, double, bool, bool)?> _totals(DocumentData d) {
    final s = d.summary;
    final coupon = s['coupon'] as Map?;
    return [
      ('Subtotal: ${DocumentData.money(s['subtotal'] as num)}', 8, false, false),
      if (coupon != null) ('Desconto (${_t(coupon['code'])}): - ${DocumentData.money(coupon['amount'] as num)}', 8, false, false),
      if (d.isDelivery) ('Taxa de entrega: ${DocumentData.money(s['deliveryFee'] as num)}', 8, false, false),
      ('Total: ${DocumentData.money(s['total'] as num)}', 10, true, false),
      ('Pagamento: ${d.paymentLabel}', 8, false, false),
    ];
  }

  /// Comprovante (FR-002, FR-003).
  static Uint8List receipt(DocumentData d) {
    final o = d.order;
    final c = d.cancellation;
    final refund = c?['refund'] as Map?;
    final address = o['address'] as Map?;
    return _render([
      (_t(d.fiscal['fiscal_trade_name'] ?? 'Coffee Shop'), 12, true, true),
      ('DEMONSTRAÇÃO', 9, true, true),
      ('Comprovante do pedido', 9, false, true),
      null,
      ('Pedido: ${_t(o['id'])}', 8, false, false),
      ('Data: ${DocumentData.dateTime(o['createdAt'] as String)}', 8, false, false),
      ('Cliente: ${_t(d.customerName)}', 8, false, false),
      if (d.isDelivery && address != null)
        for (final l in _wrap('Entrega: ${_t(address['line'])}')) (l, 8, false, false)
      else
        ('Retirada na loja', 8, false, false),
      ('Situação: ${DocumentData.statusLabel(o['status'] as String?)}', 8, true, false),
      null,
      ..._items(d),
      null,
      ..._totals(d),
      if (c != null) ...[
        null,
        ('PEDIDO CANCELADO', 10, true, true),
        if (refund != null) ...[
          ('Valor devolvido: ${DocumentData.money(refund['amount'] as num)}', 8, false, false),
          ('Taxa de entrega retida: ${DocumentData.money(refund['retainedDeliveryFee'] as num)}', 8, false, false),
          ('Taxa de cancelamento: ${DocumentData.money(refund['retainedCancellationFee'] as num)}', 8, false, false),
          ('Reembolso: ${_refundLabel(refund['status'])}', 8, false, false),
        ],
      ],
      null,
      (notFiscal, 8, true, true),
    ]);
  }

  static String _refundLabel(Object? s) => switch (s) {
        'processing' => 'processando',
        'available' => 'disponível para solicitar',
        'requested' => 'solicitado',
        'refunded' => 'concluído',
        'failed' => 'não concluído',
        _ => '$s',
      };

  /// DANFE NFC-e (T012), com o QR para a página de demonstração.
  static Uint8List danfe(DocumentData d, {required String qrUrl}) {
    final nf = d.invoice!;
    final key = nf['accessKey'] as String;
    final image = QrImage(QrCode(payload: QrPayload.fromString(qrUrl), errorCorrectLevel: QrErrorCorrectLevel.medium));
    final modules = [
      for (var y = 0; y < image.moduleCount; y++) [for (var x = 0; x < image.moduleCount; x++) image.isDark(y, x)],
    ];
    final cnpj = AccessKey.digits(d.fiscal['fiscal_cnpj'] ?? '');
    return _render([
      (_t(d.fiscal['fiscal_company_name']), 9, true, true),
      ('CNPJ ${cnpj.length == 14 ? DemoCnpj.format(cnpj) : cnpj} · IE ${_t(d.fiscal['fiscal_ie'])}', 7, false, true),
      for (final l in _wrap(_t(d.fiscal['fiscal_address']), 50)) (l, 7, false, true),
      null,
      ('DANFE NFC-e — Documento Auxiliar da', 8, true, true),
      ('Nota Fiscal de Consumidor Eletrônica', 8, true, true),
      (DocumentData.demoBanner, 7, true, true),
      if (d.invoiceCancelled) ('NOTA CANCELADA', 12, true, true),
      null,
      ..._items(d),
      null,
      ..._totals(d),
      null,
      ('NFC-e nº ${nf['number']} · Série ${nf['series']}', 8, false, false),
      ('Emissão: ${DocumentData.dateTime(nf['issuedAt'] as String)}', 8, false, false),
      ('Protocolo: ${_t(d.protocol)}', 8, false, false),
      ('Chave de acesso:', 8, true, false),
      for (var i = 0; i < 44; i += 22) (key.substring(i, i + 22).replaceAllMapped(RegExp(r'(\d{4})'), (m) => '${m[1]} ').trim(), 8, false, false),
      ('Consumidor: ${_t(d.customerName)}', 8, false, false),
      ('Consulta pelo QR (página de demonstração):', 7, false, true),
    ], qr: modules);
  }
}
