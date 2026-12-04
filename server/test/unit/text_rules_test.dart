import 'package:coffee_server/src/validation/text_rules.dart';
import 'package:test/test.dart';

/// 019 T004: a proteção do comentário (FR-014). Os maliciosos completos vão para a esteira (onda 7).
void main() {
  CleanText c(Object? s) => TextRules.reviewComment(s);

  test('texto malicioso fica como texto (a proteção é na exibição e nas consultas parametrizadas)', () {
    expect(c("' OR '1'='1").value, "' OR '1'='1");
    expect(c('<script>alert(1)</script>').value, '<script>alert(1)</script>');
    expect(c('"><img src=x onerror=alert(1)>').problem, isNull);
  });

  test('controle, invisíveis e bidi são removidos; quebras ficam no máximo 3', () {
    expect(c('a\u0000b\u0007c').value, 'abc');
    expect(c('caf\u{200B}é\u{202E}bom\u{FEFF}').value, 'cafébom');
    expect(c('👨\u{200D}👩').value, '👨\u{200D}👩'); // o ZWJ do emoji composto fica
    expect(c('a\r\nb').value, 'a\nb');
    expect(c('a\n\n\n\n\n\nb').value, 'a\n\n\nb');
  });

  test('250 caracteres como o cliente vê, com emoji composto', () {
    const family = '👨‍👩‍👧';
    expect(c(family * 250).problem, isNull);
    expect(c(family * 251).problem, 'length');
    expect(c('a' * 250).problem, isNull);
    expect(c('a' * 251).problem, 'length');
  });

  test('só espaços → null; tipo errado → type; ausente → null', () {
    expect((c('   \n ').value, c('   ').problem), (null, null));
    expect(c(42).problem, 'type');
    expect(c(null).value, isNull);
  });
}
