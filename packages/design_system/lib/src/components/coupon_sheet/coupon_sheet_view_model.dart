import 'package:flutter/widgets.dart';

import '../action_button/action_button_view_model.dart';
import '../text_field/app_text_field_view_model.dart';

/// Um cupom de "Seus cupons" (022-A R2): código, regra, validade e "Usar".
@immutable
class CouponSheetItemViewModel {
  const CouponSheetItemViewModel({
    required this.code,
    required this.rule,
    required this.validityLabel,
    required this.useButton,
    this.isApplied = false,
  });

  final String code;
  final String rule;

  /// "Vence em 02/01" ou "Vence hoje".
  final String validityLabel;
  final ActionButtonViewModel useButton;
  final bool isApplied;
}

/// Folha "Adicionar cupom" (022-A R2): o campo do código e, abaixo, os cupons da carteira.
@immutable
class CouponSheetViewModel {
  const CouponSheetViewModel({
    required this.title,
    required this.codeField,
    required this.applyButton,
    required this.walletTitle,
    required this.items,
    required this.emptyText,
    this.isLoadingWallet = false,
  });

  final String title;
  final AppTextFieldViewModel codeField;
  final ActionButtonViewModel applyButton;
  final String walletTitle;
  final List<CouponSheetItemViewModel> items;
  final String emptyText;
  final bool isLoadingWallet;
}
