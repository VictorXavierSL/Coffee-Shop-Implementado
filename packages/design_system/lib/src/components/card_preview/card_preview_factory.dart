import 'card_preview_view_model.dart';

abstract final class CardPreviewFactory {
  /// [digits]: só os dígitos digitados (até 19); [expiry]: "MM/AA" ou parcial.
  static CardPreviewViewModel make({
    required String brand,
    required String brandLabel,
    required String digits,
    required String holder,
    required String expiry,
  }) {
    final length = digits.length > 16 ? digits.length : 16;
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(i < digits.length ? digits[i] : '•');
    }
    return CardPreviewViewModel(
      brand: brand,
      brandLabel: brandLabel,
      numberLabel: buffer.toString(),
      holderLabel: holder.trim().isEmpty ? 'NOME IMPRESSO' : holder.trim().toUpperCase(),
      expiryLabel: expiry.isEmpty ? 'MM/AA' : expiry,
    );
  }
}
