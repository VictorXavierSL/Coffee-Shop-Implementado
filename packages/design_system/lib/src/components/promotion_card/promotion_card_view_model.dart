import 'package:flutter/widgets.dart';

import '../action_button/action_button_view_model.dart';

/// Card de uma promoção na tela Promoções (022-A US2): selo, título, regra, validade e o cupom,
/// com "Salvar cupom" (ou "Salvo") e "Ver cafés" quando só alguns cafés participam.
@immutable
class PromotionCardViewModel {
  const PromotionCardViewModel({
    required this.tag,
    required this.title,
    required this.rule,
    required this.validityLabel,
    required this.couponCode,
    required this.saveButton,
    this.productsButton,
    this.isHighlighted = false,
    this.imageSource,
  });

  final String tag;
  final String title;
  final String rule;

  /// "Válido até 01/12".
  final String validityLabel;
  final String couponCode;

  /// "Salvar cupom" ou "Salvo" (desativado).
  final ActionButtonViewModel saveButton;

  /// "Ver cafés" (só com cafés participantes).
  final ActionButtonViewModel? productsButton;

  /// A promoção do banner, em destaque no topo.
  final bool isHighlighted;
  final String? imageSource;

  String get semanticLabel => '$tag, $title. $rule. $validityLabel. Cupom $couponCode';
}
