import 'package:flutter/widgets.dart';

import '../../animations/state_animation_id.dart';

/// Desfecho do pagamento (spec 003 US3).
enum PaymentOutcome { approved, declined, refunded }

/// Um botão do resultado: o texto e o destino (passado ao `onExitTo` depois da saída).
@immutable
class PaymentResultAction {
  const PaymentResultAction({required this.label, required this.destination});

  final String label;

  /// Identificador do destino que a cena entende (ex.: `tracking`, `menu`, `cart`).
  final String destination;
}

/// Resultado do pagamento em tela inteira (data-model: PaymentResultViewModel).
///
/// Regras: símbolo e texto só depois de a tela estar coberta (FR-001a); nunca avança sozinha
/// (FR-001b); nenhum botão descarta o carrinho; a saída é contínua e só então chama [onExitTo].
@immutable
class PaymentResultViewModel {
  const PaymentResultViewModel({
    required this.outcome,
    required this.title,
    required this.message,
    required this.primary,
    required this.secondary,
    required this.onExitTo,
  });

  final PaymentOutcome outcome;
  final String title;
  final String message;
  final PaymentResultAction primary;
  final PaymentResultAction secondary;
  final ValueChanged<String> onExitTo;

  StateAnimationId get animation =>
      outcome == PaymentOutcome.approved ? StateAnimationId.paymentSuccess : StateAnimationId.paymentFailure;
}
