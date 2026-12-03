import 'package:flutter/widgets.dart';

/// Uma forma de pagamento escolhível (007 US3): ícone, título, detalhe e marcado.
@immutable
class PaymentMethodTileViewModel {
  const PaymentMethodTileViewModel({
    required this.icon,
    required this.title,
    required this.isSelected,
    this.detail,
    this.onTap,
  });

  final IconData icon;

  /// "Pix", "Cartão de crédito", "Visa •••• 4242".
  final String title;

  /// "Aprovação na hora", "Validade 12/30".
  final String? detail;
  final bool isSelected;
  final VoidCallback? onTap;
}
