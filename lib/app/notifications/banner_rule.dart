import 'package:core/core.dart';

import 'screen_tracker.dart';

/// O que fazer com uma notificação nova (020 FR-007, R5).
enum BannerDecision {
  /// Mostra o aviso curto agora.
  show,

  /// Espera (animação em tela inteira tocando): sai quando ela acabar.
  hold,

  /// Não mostra: a Home já mostra o contador; a tela daquele assunto já mostra a mudança.
  drop,
}

/// Regra pura do aviso curto.
BannerDecision bannerDecision(ScreenSubject current, AppNotification n) {
  if (current.kind == ScreenKind.fullScreenAnimation) return BannerDecision.hold;
  final same = n.orderId != null && current.orderId == n.orderId;
  return switch (current.kind) {
    ScreenKind.home || ScreenKind.notifications => BannerDecision.drop,
    ScreenKind.orderDetail when same && n.screen == NotificationScreen.orderDetail => BannerDecision.drop,
    ScreenKind.pix when same && n.screen == NotificationScreen.pix => BannerDecision.drop,
    ScreenKind.orderRating when same && n.screen == NotificationScreen.orderRating => BannerDecision.drop,
    _ => BannerDecision.show,
  };
}
