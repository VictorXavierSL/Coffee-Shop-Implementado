import 'package:flutter/widgets.dart';

/// Frente do cartão que toma forma enquanto o cliente digita (011-A, US2). O código de
/// segurança nunca aparece.
@immutable
class CardPreviewViewModel {
  const CardPreviewViewModel({
    required this.brand,
    required this.brandLabel,
    required this.numberLabel,
    required this.holderLabel,
    required this.expiryLabel,
  });

  /// `visa`, `mastercard`, `elo` ou `other` (escolhe as cores).
  final String brand;

  /// "Visa", "Mastercard", "Elo" ou "Cartão".
  final String brandLabel;

  /// "4242 4242 •••• ••••": o que foi digitado, o resto em "•".
  final String numberLabel;
  final String holderLabel;
  final String expiryLabel;

  String get semanticLabel => 'Cartão $brandLabel, $numberLabel, $holderLabel, validade $expiryLabel';
}
