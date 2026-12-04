import 'package:flutter/material.dart';

import 'payment_method_tile_view_model.dart';

abstract final class PaymentMethodTileFactory {
  static PaymentMethodTileViewModel pix({required bool isSelected, VoidCallback? onTap}) => PaymentMethodTileViewModel(
        icon: Icons.qr_code_2_rounded,
        title: 'Pix',
        detail: 'Pague com o código Pix',
        isSelected: isSelected,
        onTap: onTap,
      );

  static PaymentMethodTileViewModel credit({required bool isSelected, VoidCallback? onTap}) =>
      PaymentMethodTileViewModel(
        icon: Icons.credit_card_rounded,
        title: 'Cartão de crédito',
        isSelected: isSelected,
        onTap: onTap,
      );

  static PaymentMethodTileViewModel debit({required bool isSelected, VoidCallback? onTap}) =>
      PaymentMethodTileViewModel(
        icon: Icons.payment_rounded,
        title: 'Cartão de débito',
        isSelected: isSelected,
        onTap: onTap,
      );

  /// Cartão salvo: "Visa •••• 4242", "ANA SOUZA · 12/30".
  static PaymentMethodTileViewModel savedCard({
    required String label,
    required String holderAndExpiry,
    required bool isSelected,
    VoidCallback? onTap,
  }) =>
      PaymentMethodTileViewModel(
        icon: Icons.credit_card_outlined,
        title: label,
        detail: holderAndExpiry,
        isSelected: isSelected,
        onTap: onTap,
      );
}
