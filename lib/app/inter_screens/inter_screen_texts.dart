/// Todos os textos de loading e de erro da onda 1, num único lugar para revisão (spec 004
/// FR-012). Regras: nenhum código HTTP nem texto técnico (FR-007); sobre o servidor, "não
/// responde" ou "indisponível", nunca "desligado" (FR-015).
abstract final class InterScreenTexts {
  // ---------------------------------------------------------------- loading (FR-002)
  static const launch = 'Preparando seu café…';
  static const login = 'Entrando…';
  static const homeFirstLoad = 'Preparando seu cardápio…';
  static const productDetail = 'Moendo os grãos…';
  static const placeOrder = 'Enviando seu pedido…';
  static const tracking = 'Localizando seu pedido…';

  // ------------------------------------------------------------- telas inteiras (FR-005)
  static const noInternetTitle = 'Sem conexão com a internet';
  static const noInternetMessage = 'Verifique o Wi-Fi ou os dados móveis.';
  static const serverDownTitle = 'Estamos fora do ar';
  static const serverDownMessage =
      'Nosso servidor não responde. Tente novamente em instantes.';
  static const unexpectedTitle = 'Algo deu errado.';
  static const unexpectedMessage =
      'Não foi possível concluir agora. Tente novamente.';
  static const productUnavailable = 'Este café está indisponível.';
  static const productUnavailableMessage =
      'Volte ao cardápio para escolher outro café.';
  static const pageNotFound = 'Esta página não existe.';
  static const orderNotFound = 'Não encontramos este pedido.';
  static const notFoundMessage = 'Vamos voltar ao início.';

  // ------------------------------------------------------------------------- ações
  static const retry = 'Tentar novamente';
  static const goMenu = 'Voltar ao cardápio';
  static const goHome = 'Ir para o início';
  static const goCart = 'Voltar ao carrinho';

  // ---------------------------------------------------------------- avisos e campos
  static const sessionExpired = 'Sessão expirada. Entre novamente.';
  static const invalidCredentials = 'Usuário ou senha incorretos.';
  static const validation = 'Confira os campos destacados.';
  static const emptyCart = 'Seu carrinho está vazio.';
  static const invalidItem =
      'Este item não está mais disponível nesse tamanho.';
  static const addressRequired =
      'Informe um endereço dentro da área de entrega.';
  static const invalidPaymentMethod = 'Escolha Pix ou cartão para pagar.';
  static const demoDisabled = 'Função de demonstração desligada.';

  /// "Muitas tentativas. Tente novamente em X minutos." — X arredondado para cima; o mesmo texto
  /// para qualquer e-mail (001 R11 L2).
  static String accountLocked(int? retryAfterSeconds) {
    final minutes = ((retryAfterSeconds ?? 900) / 60).ceil().clamp(1, 1440);
    return 'Muitas tentativas. Tente novamente em $minutes ${minutes == 1 ? 'minuto' : 'minutos'}.';
  }
}
