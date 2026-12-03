import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/src/validation/validator.dart';
import 'package:test/test.dart';

void main() {
  List<String> rules(List<Map<String, String>> p) => [for (final f in p) '${f['field']}:${f['rule']}'];

  test('login: tipos errados viram problema, não exceção', () {
    expect(rules(Validator.login({'email': 12, 'password': true})), ['email:type', 'password:type']);
    expect(rules(Validator.login({})), ['email:required', 'password:required']);
    expect(rules(Validator.login({'email': 'a@b.co', 'password': '123456', 'extra': 1})), ['extra:unknown']);
    expect(Validator.login({'email': ' Ana@Coffee.dev ', 'password': '123456'}), isEmpty);
  });

  test('textos maliciosos da 001 R8 nunca quebram a validação', () {
    for (final text in maliciousTexts) {
      expect(() => Validator.login({'email': text, 'password': text}), returnsNormally);
      expect(() => Validator.productQuery({'q': text, 'categoryId': text}), returnsNormally);
      expect(() => Validator.pathId(text), returnsNormally);
      final problems = Validator.orderBody({
        'deliveryType': 'deliver',
        'paymentMethod': 'pix',
        'address': {'title': text, 'line': text},
        'items': [
          {'productId': text, 'size': 'M', 'quantity': 1},
        ],
      }, order: true);
      // '_' casa com o padrão de id do contrato; os demais são recusados antes do banco.
      expect(problems.isEmpty, Validator.id.hasMatch(text), reason: 'id "$text"');
    }
  });

  test('busca: q até 60 e categoryId no formato de id', () {
    expect(rules(Validator.productQuery({'q': 'x' * 61})), ['q:length']);
    expect(rules(Validator.productQuery({'categoryId': 'Latte!'})), ['categoryId:format']);
    expect(Validator.productQuery({'q': '%_', 'categoryId': 'latte'}), isEmpty);
  });

  test('escape do LIKE: % e _ viram texto comum', () {
    expect(Validator.escapeLike(r'50%_a\b'), r'50\%\_a\\b');
  });

  test('itens: quantidade 1–20, tamanho S/M/L, no máximo 30 itens', () {
    Map<String, dynamic> body(Object items) => {'deliveryType': 'pick_up', 'items': items};
    expect(rules(Validator.orderBody(body([
      {'productId': 'p_a', 'size': 'X', 'quantity': 21},
    ]), order: false)), ['items[0].size:enum', 'items[0].quantity:range']);
    expect(rules(Validator.orderBody(body(List.filled(31, {'productId': 'p_a', 'size': 'M', 'quantity': 1})), order: false)),
        ['items:maxItems']);
    expect(rules(Validator.orderBody(body('x'), order: false)), ['items:type']);
  });
}
