/// Chave de acesso da NFC-e (018 R4): 44 dígitos, o último é o dígito verificador (módulo 11).
abstract final class AccessKey {
  /// cUF 17 (TO) + AAMM + CNPJ (14) + modelo 65 + série (3) + número (9) + tpEmis 1 + código (8) + DV.
  static String build({
    required DateTime issuedAt,
    required String cnpj,
    required int series,
    required int number,
    required int code,
  }) {
    final yy = (issuedAt.year % 100).toString().padLeft(2, '0');
    final mm = issuedAt.month.toString().padLeft(2, '0');
    final base = '17$yy$mm${digits(cnpj)}65${series.toString().padLeft(3, '0')}'
        '${number.toString().padLeft(9, '0')}1${code.toString().padLeft(8, '0')}';
    return '$base${mod11(base)}';
  }

  /// Dígito verificador: pesos 2 a 9 da direita para a esquerda; resto < 2 → 0.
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

  static bool isValid(String key) =>
      RegExp(r'^\d{44}$').hasMatch(key) && mod11(key.substring(0, 43)) == int.parse(key[43]);

  static String digits(String s) => s.replaceAll(RegExp(r'\D'), '');
}

/// CNPJ fictício (018 R5): prefixo `99.999.999/0001-` com os dígitos verificadores calculados.
abstract final class DemoCnpj {
  static String make([String base12 = '999999990001']) {
    int dv(String s, List<int> w) {
      var sum = 0;
      for (var i = 0; i < s.length; i++) {
        sum += int.parse(s[i]) * w[i];
      }
      final r = sum % 11;
      return r < 2 ? 0 : 11 - r;
    }

    final d1 = dv(base12, const [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
    final d2 = dv('$base12$d1', const [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]);
    return '$base12$d1$d2';
  }

  static String format(String c) =>
      '${c.substring(0, 2)}.${c.substring(2, 5)}.${c.substring(5, 8)}/${c.substring(8, 12)}-${c.substring(12)}';
}
