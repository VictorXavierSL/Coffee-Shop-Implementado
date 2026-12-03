/// Regras puras do cadastro de cartão de demonstração (011-A research R2). Espelhada no `core`
/// (`CardFormat`), com os mesmos casos de teste.
abstract final class CardBrand {
  static final _digitsOnly = RegExp(r'^[0-9]+$');
  static final _separators = RegExp(r'[ \-]');
  static final _expiry = RegExp(r'^(0[1-9]|1[0-2])/([0-9]{2})$');
  static final _cvv = RegExp(r'^[0-9]{3,4}$');
  static final _holder = RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ .'\-]+$");
  static final _spaces = RegExp(r'\s+');

  /// Prefixos Elo (lista fechada e curta, documentada em docs/SIMULACOES.md).
  static const eloPrefixes = ['636368', '636297', '504175', '438935', '451416', '457631', '457632'];
  static const eloRanges = [(506699, 506778), (509000, 509999), (650031, 650033)];

  /// Tira espaços e traços; `null` se sobrar algo que não é dígito.
  static String? clean(String raw) {
    final digits = raw.replaceAll(_separators, '');
    return _digitsOnly.hasMatch(digits) ? digits : null;
  }

  static bool luhn(String digits) {
    var sum = 0;
    var double = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var d = digits.codeUnitAt(i) - 48;
      if (double) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      double = !double;
    }
    return sum % 10 == 0;
  }

  /// `elo`, `visa`, `mastercard` ou `other` (Elo primeiro: alguns começam com 4).
  static String brandOf(String digits) {
    if (digits.length >= 6) {
      final six = digits.substring(0, 6);
      if (eloPrefixes.contains(six)) return 'elo';
      final n = int.parse(six);
      if (eloRanges.any((r) => n >= r.$1 && n <= r.$2)) return 'elo';
    }
    if (digits.startsWith('4')) return 'visa';
    if (digits.length >= 4) {
      final two = int.parse(digits.substring(0, 2));
      final four = int.parse(digits.substring(0, 4));
      if ((two >= 51 && two <= 55) || (four >= 2221 && four <= 2720)) return 'mastercard';
    }
    return 'other';
  }

  /// Nome impresso: espaços juntados, maiúsculas.
  static String holder(String raw) => raw.trim().replaceAll(_spaces, ' ').toUpperCase();

  /// Agora em Palmas (America/Araguaina, UTC−3 o ano todo).
  static DateTime palmas(DateTime now) => now.toUtc().subtract(const Duration(hours: 3));

  /// Confere os quatro campos. Devolve os problemas `{field, rule}` (todos de uma vez; a validade
  /// vencida só depois de o formato estar certo) ou o cartão pronto para gravar.
  static ({List<Map<String, String>> problems, ({String brand, String last4, String holder, int month, int year})? card})
      check(Map<String, dynamic> body, DateTime now) {
    Map<String, String> f(String field, String rule) => {'field': field, 'rule': rule};
    final problems = <Map<String, String>>[];

    final number = body['number'];
    String? digits;
    if (number is! String) {
      problems.add(f('number', number == null ? 'required' : 'type'));
    } else if (number.length > 32 || (digits = clean(number)) == null || digits!.length < 13 || digits.length > 19) {
      problems.add(f('number', 'format'));
    } else if (!luhn(digits)) {
      problems.add(f('number', 'luhn'));
    }

    final name = body['holderName'];
    String? holderName;
    if (name is! String) {
      problems.add(f('holderName', name == null ? 'required' : 'type'));
    } else {
      holderName = holder(name);
      if (name.length > 40 || holderName.length < 2 || holderName.length > 26 || !_holder.hasMatch(holderName)) {
        problems.add(f('holderName', 'format'));
      }
    }

    final exp = body['expiry'];
    RegExpMatch? m;
    if (exp is! String) {
      problems.add(f('expiry', exp == null ? 'required' : 'type'));
    } else if ((m = _expiry.firstMatch(exp)) == null) {
      problems.add(f('expiry', 'format'));
    }

    final cvv = body['cvv'];
    if (cvv is! String) {
      problems.add(f('cvv', cvv == null ? 'required' : 'type'));
    } else if (!_cvv.hasMatch(cvv)) {
      problems.add(f('cvv', 'format'));
    }

    if (problems.isNotEmpty) return (problems: problems, card: null);

    final month = int.parse(m!.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    final today = palmas(now);
    final current = today.year * 12 + today.month;
    final given = year * 12 + month;
    if (given < current) return (problems: [f('expiry', 'expired')], card: null);
    if (given > current + 20 * 12) return (problems: [f('expiry', 'too_far')], card: null);

    return (
      problems: const <Map<String, String>>[],
      card: (brand: brandOf(digits!), last4: digits.substring(digits.length - 4), holder: holderName!, month: month, year: year),
    );
  }
}
