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

  /// E-mail ou nome de usuário (login da 005).
  static String? identifier(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Informe seu e-mail ou usuário.';
    if (v.contains('@')) return _emailPattern.hasMatch(v) ? null : 'E-mail inválido.';
    return v.length > 254 ? 'Usuário inválido.' : null;
  }

  /// Nome de usuário do cadastro: 3–20, começa com letra; letras minúsculas, números, ponto e _.
  static String? username(String value) {
    final v = value.trim().toLowerCase();
    if (v.isEmpty) return 'Escolha um nome de usuário.';
    return RegExp(r'^[a-z][a-z0-9._]{2,19}$').hasMatch(v)
        ? null
        : 'De 3 a 20 caracteres, começando por letra: letras, números, ponto e _.';
  }

  /// Nome completo: 1–80.
  static String? name(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Informe seu nome.';
    return v.length > 80 ? 'Até 80 caracteres.' : null;
  }

  /// Senha nova (005 R10): 8–72, ao menos uma letra e um número.
  static String? newPassword(String value) {
    if (value.length < 8 || value.length > 72) return 'A senha precisa ter de 8 a 72 caracteres.';
    if (!RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(value)) return 'Use ao menos uma letra.';
    if (!RegExp(r'\d').hasMatch(value)) return 'Use ao menos um número.';
    return null;
  }
}

/// Formatação de valores para exibição.
abstract final class Formatters {
  /// 10 → "10"; 15.0 → "15"; 12.5 → "12,5" (taxa de cancelamento configurada, 025).
  static String percent(num value) {
    if (value == value.roundToDouble()) return '${value.round()}';
    return value.toString().replaceAll('.', ',');
  }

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
