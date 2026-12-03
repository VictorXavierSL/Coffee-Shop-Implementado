/// Validações de formulário. Retornam a mensagem de erro ou `null` se válido.
abstract final class Validators {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String value, {String field = 'Campo'}) =>
      value.trim().isEmpty ? '$field é obrigatório.' : null;

  static String? email(String value) {
    if (value.trim().isEmpty) return 'Informe seu e-mail.';
    return _emailPattern.hasMatch(value.trim()) ? null : 'E-mail inválido.';
  }

  static String? password(String value, {int minLength = 6}) {
    if (value.isEmpty) return 'Informe sua senha.';
    return value.length < minLength ? 'A senha deve ter ao menos $minLength caracteres.' : null;
  }
}

/// Formatação de valores para exibição.
abstract final class Formatters {
  /// 14.9 → "R$ 14,90"; 1234.5 → "R$ 1.234,50". Moeda obrigatória: real (constitution).
  static String money(double value) {
    final cents = (value * 100).round();
    final negative = cents < 0;
    final abs = cents.abs();
    final reais = (abs ~/ 100).toString();
    final buffer = StringBuffer();
    for (var i = 0; i < reais.length; i++) {
      if (i > 0 && (reais.length - i) % 3 == 0) buffer.write('.');
      buffer.write(reais[i]);
    }
    final centavos = (abs % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}R\$ $buffer,$centavos';
  }

  /// 2026-10-30 → "30/10/2026".
  static String date(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year}';
  }
}
