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

  // ----------------------------------------------------------------- onda 2 (005, 021-A, 014-A)
  static const register = 'Criando sua conta…';
  static const confirmingEmail = 'Confirmando e-mail…';
  static const emailConfirmed = 'E-mail confirmado';
  static const welcomeBack = 'Entrando…';
  static const sendingCode = 'Enviando o código…';
  static const changingPassword = 'Trocando a senha…';
  static const readingTerms = 'Abrindo o documento…';
  static const acceptingTerms = 'Salvando seu aceite…';
  static const savingAddress = 'Salvando seu endereço…';
  static const lookingUpCep = 'Buscando o CEP…';
  static const emailTaken = 'Este e-mail já tem conta. Entre ou recupere a senha.';
  static const usernameTaken = 'Este nome de usuário já está em uso. Escolha outro.';
  static const termsOutdated = 'Os termos foram atualizados. Leia a versão nova e aceite para continuar.';
  static const termsRequired = 'Atualizamos nossos termos. Aceite para continuar.';
  static const invalidGrant = 'Não foi possível entrar com essa conta. Tente de novo.';
  static const rememberedNotFound = 'Não encontramos uma conta lembrada neste aparelho.';
  static const sessionEnded = 'Sua sessão terminou. Digite a senha para entrar.';
  static const invalidCode = 'Código inválido ou vencido. Peça um novo.';
  static const codeSent = 'Se existir uma conta, enviamos um código.';
  static const passwordChanged = 'Senha alterada. Entre com a nova senha.';
  static const avatarTooLarge = 'A foto passa de 5 MB. Escolha outra.';
  static const avatarUnsupported = 'Envie uma foto JPG ou PNG.';
  static const cepNotFound = 'CEP não encontrado. Confira os números.';
  static const invalidCep = 'Informe um CEP com 8 dígitos.';
  static const outsideServiceArea = 'Entregamos apenas em Palmas - TO.';
  static const cepFallback = 'Não conseguimos buscar a rua agora. Digite a rua e o setor.';

  // ----------------------------------------------------------------- onda 3 (006, 031)
  static const favoritesLoad = 'Buscando seus favoritos…';
  static const favoriteFailed = 'Não foi possível salvar o favorito.';
  static const reviewsFailed = 'Não foi possível carregar as avaliações.';
  static const catalogLoad = 'Abrindo o catálogo…';
  static const noResults = 'Nenhum café encontrado';
  static const noResultsMessage = 'Tente outro nome ou veja o catálogo.';
  static const emptyCategory = 'Nenhum café deste tipo no momento';

  /// "Muitas tentativas. Tente novamente em X minutos." — X arredondado para cima; o mesmo texto
  /// para qualquer e-mail (001 R11 L2).
  static String accountLocked(int? retryAfterSeconds) {
    final minutes = ((retryAfterSeconds ?? 900) / 60).ceil().clamp(1, 1440);
    return 'Muitas tentativas. Tente novamente em $minutes ${minutes == 1 ? 'minuto' : 'minutos'}.';
  }
}
