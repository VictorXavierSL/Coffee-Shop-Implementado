import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

/// 018 T007: chave de acesso, CNPJ fictício e texto seguro para o XML.
void main() {
  test('chave de 44 dígitos com DV módulo 11', () {
    final key = AccessKey.build(issuedAt: DateTime.utc(2026, 12, 3), cnpj: DemoCnpj.make(), series: 1, number: 42, code: 12345678);
    expect(key, hasLength(44));
    expect(key.substring(0, 6), '172612');
    expect(AccessKey.isValid(key), isTrue);
    final wrong = '${key.substring(0, 43)}${(int.parse(key[43]) + 1) % 10}';
    expect(AccessKey.isValid(wrong), isFalse);
  });

  test('CNPJ fictício 99.999.999/0001-91', () {
    expect(DemoCnpj.format(DemoCnpj.make()), '99.999.999/0001-91');
  });

  test('xmlText escapa e tira controle e invisíveis', () {
    expect(XmlText.escape('<script>alert("x")</script> & \'a\''),
        '&lt;script&gt;alert(&quot;x&quot;)&lt;/script&gt; &amp; &apos;a&apos;');
    expect(XmlText.escape(']]>'), ']]&gt;');
    expect(XmlText.escape('&xxe;'), '&amp;xxe;');
    final hidden = String.fromCharCodes([0x41, 0x200B, 0x42, 0x202E, 0x43, 0x07]);
    expect(XmlText.clean(hidden), 'ABC');
    expect(XmlText.clean('linha\num'), 'linha um');
  });
}
