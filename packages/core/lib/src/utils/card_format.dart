import '../models/models.dart';

/// Rascunho do cadastro de cartão (011-A): vive só na memória da ViewModel e some ao fechar a
/// tela. Nunca é gravado nem registrado.
class CardDraft {
  const CardDraft({this.number = '', this.holderName = '', this.expiry = '', this.cvv = ''});
  final String number;
  final String holderName;
  final String expiry;
  final String cvv;

  bool get isEmpty => number.isEmpty && holderName.isEmpty && expiry.isEmpty && cvv.isEmpty;

  CardDraft copyWith({String? number, String? holderName, String? expiry, String? cvv}) => CardDraft(
        number: number ?? this.number,
        holderName: holderName ?? this.holderName,
        expiry: expiry ?? this.expiry,
        cvv: cvv ?? this.cvv,
      );

  Json toJson() => {'number': number, 'holderName': holderName, 'expiry': expiry, 'cvv': cvv};
}

/// Ajuda do cadastro de cartão no app (011-A research R2): as mesmas regras de
/// `server/lib/src/payments/card_brand.dart`, mas quem decide é o servidor.
abstract final class CardFormat {
  static final _separators = RegExp(r'[ \-]');
  static final _digitsOnly = RegExp(r'^[0-9]+$');
  static final _expiry = RegExp(r'^(0[1-9]|1[0-2])/([0-9]{2})$');
  static final _cvv = RegExp(r'^[0-9]{3,4}$');
  static final _holder = RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ .'\-]+$");
  static final _spaces = RegExp(r'\s+');

  static const eloPrefixes = ['636368', '636297', '504175', '438935', '451416', '457631', '457632'];
  static const eloRanges = [(506699, 506778), (509000, 509999), (650031, 650033)];

  static String? clean(String raw) {
    final digits = raw.replaceAll(_separators, '');
    return _digitsOnly.hasMatch(digits) ? digits : null;
  }

  static bool luhn(String digits) {
    var sum = 0;
    var twice = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var d = digits.codeUnitAt(i) - 48;
      if (twice) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      twice = !twice;
    }
    return sum % 10 == 0;
  }

  static CardBrand brandOf(String digits) {
    if (digits.length >= 6) {
      final six = digits.substring(0, 6);
      if (eloPrefixes.contains(six)) return CardBrand.elo;
      final n = int.parse(six);
      if (eloRanges.any((r) => n >= r.$1 && n <= r.$2)) return CardBrand.elo;
    }
    if (digits.startsWith('4')) return CardBrand.visa;
    if (digits.length >= 4) {
      final two = int.parse(digits.substring(0, 2));
      final four = int.parse(digits.substring(0, 4));
      if ((two >= 51 && two <= 55) || (four >= 2221 && four <= 2720)) return CardBrand.mastercard;
    }
    return CardBrand.other;
  }

  /// Só os dígitos, agrupados de 4 em 4 (até 19).
  static String group(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final cut = digits.length > 19 ? digits.substring(0, 19) : digits;
    final buffer = StringBuffer();
    for (var i = 0; i < cut.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(cut[i]);
    }
    return buffer.toString();
  }

  /// "MMAA" digitado vira "MM/AA".
  static String expiryMask(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final cut = digits.length > 4 ? digits.substring(0, 4) : digits;
    return cut.length <= 2 ? cut : '${cut.substring(0, 2)}/${cut.substring(2)}';
  }

  static String holder(String raw) => raw.trim().replaceAll(_spaces, ' ').toUpperCase();

  /// Mensagem por campo (`number`, `holderName`, `expiry`, `cvv`); vazio = tudo certo.
  static Map<String, String> validate(CardDraft d, DateTime now) {
    final out = <String, String>{};
    final digits = clean(d.number);
    if (digits == null || digits.length < 13 || digits.length > 19) {
      out['number'] = 'Número de cartão incompleto.';
    } else if (!luhn(digits)) {
      out['number'] = 'Número de cartão inválido. Confira os dígitos.';
    }
    final name = holder(d.holderName);
    if (name.length < 2 || name.length > 26 || !_holder.hasMatch(name)) {
      out['holderName'] = 'Use o nome como está no cartão (2 a 26 letras).';
    }
    final m = _expiry.firstMatch(d.expiry);
    if (m == null) {
      out['expiry'] = 'Use o formato MM/AA.';
    } else {
      final today = now.toUtc().subtract(const Duration(hours: 3));
      final given = (2000 + int.parse(m.group(2)!)) * 12 + int.parse(m.group(1)!);
      final current = today.year * 12 + today.month;
      if (given < current) {
        out['expiry'] = 'Cartão vencido.';
      } else if (given > current + 240) {
        out['expiry'] = 'Validade muito distante.';
      }
    }
    if (!_cvv.hasMatch(d.cvv)) out['cvv'] = 'O código tem 3 ou 4 dígitos.';
    return out;
  }

  /// Mensagem do campo para a regra que o servidor devolveu (`400 validation_error`).
  static String messageFor(String field, String rule) => switch ((field, rule)) {
        ('number', 'luhn') => 'Número de cartão inválido. Confira os dígitos.',
        ('number', _) => 'Número de cartão incompleto.',
        ('holderName', _) => 'Use o nome como está no cartão (2 a 26 letras).',
        ('expiry', 'expired') => 'Cartão vencido.',
        ('expiry', 'too_far') => 'Validade muito distante.',
        ('expiry', _) => 'Use o formato MM/AA.',
        ('cvv', _) => 'O código tem 3 ou 4 dígitos.',
        _ => 'Confira este campo.',
      };
}
