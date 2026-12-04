import 'access_key.dart';
import 'document_data.dart';
import 'xml_text.dart';

/// XML da NFC-e de demonstração (018 R6): leiaute simplificado 4.00, `tpAmb = 2` (homologação),
/// "SEM VALOR FISCAL", sem DTD nem entidades. Cada valor passa pelo [XmlText.escape].
abstract final class NfceXml {
  static String build(DocumentData d, {required String qrUrl}) {
    final nf = d.invoice!;
    final key = nf['accessKey'] as String;
    final s = d.summary;
    String e(Object? v) => XmlText.escape(v?.toString());
    String n(num v) => v.toStringAsFixed(2);
    final tPag = switch (d.payment?['method'] ?? d.order['paymentMethod']) { 'credit' => '03', 'debit' => '04', _ => '17' };
    final b = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8"?>\n')
      ..write('<nfeProc versao="4.00"><NFe><infNFe Id="NFe${e(key)}" versao="4.00">')
      ..write('<ide><cUF>17</cUF><mod>65</mod><serie>${nf['series']}</serie><nNF>${nf['number']}</nNF>')
      ..write('<dhEmi>${e(nf['issuedAt'])}</dhEmi><tpAmb>2</tpAmb><tpEmis>1</tpEmis></ide>')
      ..write('<emit><CNPJ>${e(AccessKey.digits(d.fiscal['fiscal_cnpj'] ?? ''))}</CNPJ>')
      ..write('<xNome>${e(d.fiscal['fiscal_company_name'])}</xNome><xFant>${e(d.fiscal['fiscal_trade_name'])}</xFant>')
      ..write('<IE>${e(d.fiscal['fiscal_ie'])}</IE><enderEmit><xLgr>${e(d.fiscal['fiscal_address'])}</xLgr></enderEmit></emit>')
      ..write('<dest><xNome>${e(d.customerName)}</xNome></dest>');
    var i = 0;
    for (final item in d.items) {
      final qty = item['quantity'] as int;
      final unit = item['unitPrice'] as num;
      final extra = item['customizationSummary'];
      final desc = '${item['name']} ${item['size']}${item['sizeMl'] == null ? '' : ' ${item['sizeMl']} ml'}'
          '${extra == null ? '' : ' ($extra)'}';
      b.write('<det nItem="${++i}"><prod><cProd>${e(item['productId'])}</cProd><xProd>${e(desc)}</xProd>'
          '<qCom>$qty</qCom><vUnCom>${n(unit)}</vUnCom><vProd>${n(unit * qty)}</vProd></prod></det>');
    }
    final coupon = (s['coupon'] as Map?)?['amount'] as num? ?? 0;
    b
      ..write('<total><ICMSTot><vProd>${n(s['subtotal'] as num)}</vProd><vDesc>${n(coupon)}</vDesc>')
      ..write('<vFrete>${n(s['deliveryFee'] as num)}</vFrete><vNF>${n(s['total'] as num)}</vNF></ICMSTot></total>')
      ..write('<pag><detPag><tPag>$tPag</tPag><vPag>${n(s['total'] as num)}</vPag></detPag></pag>')
      ..write('<infAdic><infCpl>${e(DocumentData.demoBanner)}</infCpl></infAdic>')
      ..write('</infNFe><infNFeSupl><qrCode>${e(qrUrl)}</qrCode></infNFeSupl></NFe>')
      ..write('<protNFe><infProt><tpAmb>2</tpAmb><chNFe>${e(key)}</chNFe><nProt>${e(d.protocol)}</nProt>')
      ..write('<cStat>${d.invoiceCancelled ? '101' : '100'}</cStat>')
      ..write('<xMotivo>${d.invoiceCancelled ? 'Cancelamento de NF-e homologado (demonstração)' : 'Autorizado o uso da NF-e (demonstração)'}</xMotivo>')
      ..write('</infProt></protNFe></nfeProc>\n');
    return b.toString();
  }
}
