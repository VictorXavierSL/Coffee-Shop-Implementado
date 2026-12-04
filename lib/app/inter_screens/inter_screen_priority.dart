/// Tipos de inter tela (spec 004, data-model: InterScreenKind).
///
/// A prioridade segue a FR-008 (maior primeiro): uma inter tela nova só substitui a atual se a
/// prioridade dela for igual ou maior (FR-009, não empilhar).
enum InterScreenKind {
  loadingFull(0, fullScreen: true),
  loadingCompact(0),
  noInternet(70, fullScreen: true),
  serverDown(60, fullScreen: true),
  /// Perfil em análise ou bloqueado (030): o app esquece a conta e abre a tela própria.
  accountState(55),
  sessionExpired(50),
  paymentResult(40, fullScreen: true),
  notFound(30, fullScreen: true),
  unavailable(30, fullScreen: true),
  unexpectedError(30, fullScreen: true),
  fieldError(20),
  inlineMessage(20),
  partialError(10);

  const InterScreenKind(this.priority, {this.fullScreen = false});

  final int priority;

  /// Mostrada pelo host por cima da cena; as outras ficam com a View da cena (campo, aviso).
  final bool fullScreen;
}

/// Ação da inter tela (FR-010): repete ou leva a um destino seguro, sem descartar o carrinho
/// nem a sessão válida.
enum InterScreenAction { retry, goHome, goMenu, goLogin, goCart, none }
