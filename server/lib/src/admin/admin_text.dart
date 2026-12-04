import '../validation/validator.dart';

/// Textos e valores que o ADM digita (portão de segurança de texto, constitution 1.5.0): sem
/// caracteres de controle, sem só espaços, tamanho em caracteres, normalizado. Exibidos como texto
/// puro no app (nunca HTML).
abstract final class AdminText {
  static List<Map<String, String>> check(Object? value, String name, int min, int max, {required bool required}) {
    if (value == null) return required ? [Validator.field(name, 'required')] : const [];
    if (value is! String) return [Validator.field(name, 'format')];
    if (Validator.hasControl(value)) return [Validator.field(name, 'control')];
    final clean = AdminText.clean(value);
    if (min > 0 && clean.isEmpty) return [Validator.field(name, 'required')];
    final length = clean.runes.length;
    if (length < min || length > max) return [Validator.field(name, 'length')];
    return const [];
  }

  /// Sem espaços nas pontas e sem espaços repetidos.
  static String clean(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Valor em reais (número) para centavos; `null` fora da faixa ou com mais de 2 casas.
  static int? cents(Object? value, {required int min, int max = 100000000}) {
    if (value is! num || value.isNaN || value.isInfinite) return null;
    final cents = (value * 100).round();
    if ((value * 100 - cents).abs() > 1e-6) return null;
    return cents < min || cents > max ? null : cents;
  }
}
