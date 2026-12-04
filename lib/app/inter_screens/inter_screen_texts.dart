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
  static const processingPayment = 'Processando pagamento…';
  static const tracking = 'Localizando seu pedido…';

  /// Detalhamento do pedido (016).
  static const orderDetail = 'Carregando seu pedido…';
  static const orderRating = 'Preparando a avaliação…';
  static const notifications = 'Buscando suas notificações…'; // 020
  static const profile = 'Abrindo seu perfil…'; // 010
  static const myCards = 'Buscando seus cartões…'; // 011-B
  static const accountDeletion = 'Conferindo a sua conta…'; // 021-B
  static const myCoupons = 'Buscando seus cupons…'; // 022-B
  static const notificationNotFound = 'Esta notificação não existe mais. Atualize a lista.'; // 020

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
  // 024: Painel de ADM.
  // 028 R1: o mesmo código para o ADM e o entregador; o texto vem do `details.role`.
  static String staffPasswordOnly({required bool codeSent, String? role}) {
    final who = role == 'entregador' ? 'Contas de entregador' : 'Contas ADM';
    return codeSent ? '$who entram só com senha. Enviamos um código para você criar a sua.' : '$who entram só com senha.';
  }
  static const forbidden = 'Acesso negado.';
  // 028: painel do entregador.
  static const alreadyTaken = 'Outro entregador já pegou este pedido.';
  static const courierLimit = 'Você já tem 3 entregas. Conclua uma antes de pegar outra.';
  static const tripStarted = 'A viagem já começou. Fale com a loja para devolver esta entrega.';
  static const nothingToStart = 'Pegue uma entrega antes de iniciar a viagem.';
  static const invalidTransition = 'Esta marcação não vale para a entrega agora. Atualize a tela.';
  static const courierInactive = 'Escolha um entregador ativo.';
  // 029: chat da entrega.
  static const chatNotOpen = 'O chat abre quando o pedido sair para entrega.';
  static const chatRateLimited = 'Aguarde um pouco para enviar.';
  static const reauthRequired = 'Confirme sua senha para continuar.';
  // 030: perfil em análise e bloqueado.
  static const accountReviewTitle = 'Seu perfil está em análise';
  static const accountReviewMessage = 'Estamos revisando sua conta. Tente entrar de novo mais tarde.';
  static const accountBlockedTitle = 'Seu perfil foi bloqueado';
  static const accountBlockedHelp = 'Se você acha que foi um engano, fale com a loja.';
  static String accountBlockedReason(String reason) => 'Motivo: ${reason.endsWith('.') ? reason : '$reason.'}';
  static const adminHome = 'Somando o dia…';
  static const adminOrders = 'Buscando os pedidos…';
  static const adminAudit = 'Abrindo o registro…';
  static const adminDemo = 'Preparando a demonstração…';
  static const adminMenu = 'Abrindo o cardápio…';
  static const adminSaving = 'Salvando…';
  static const adminPromotions = 'Buscando as promoções…';
  static const adminCoupons = 'Buscando os cupons…';
  static const adminFees = 'Buscando as taxas…';
  static const adminReviews = 'Abrindo a fila de revisão…';
  static const adminUsers = 'Buscando as contas…';
  static const adminRatings = 'Buscando as avaliações…';
  static const adminDashboard = 'Somando o período…'; // 027
  static const adminRegions = 'Buscando as regiões…';
  static const adminStatus = 'Conferindo os serviços…';
  static const courierHome = 'Buscando as entregas…'; // 028
  static const courierDelivery = 'Abrindo a entrega…';
  static const courierSaving = 'Registrando…';
  static const orderChat = 'Abrindo a conversa…'; // 029
  static const adminChats = 'Buscando as conversas…';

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

  /// 014-B: o serviço de mapa não acha caminho até o pino.
  static const noRoute = 'Não achamos um caminho até este ponto. Arraste o pino para a rua.';

  /// 016: a ação não vale para o pedido agora.
  static const invalidOrderState = 'Esta ação não vale para o pedido agora. Atualize a tela.';

  /// 017.
  static const cancelNotAllowed = 'Seu pedido já saiu para entrega e não pode mais ser cancelado.';
  static const refundNotAvailable = 'O reembolso ainda não está disponível. Aguarde um instante.';
  static const receiptNotAvailable = 'O comprovante fica disponível depois que o pagamento é aprovado.';
  static const invoiceNotReady = 'A nota ainda está em processamento. Tente de novo em instantes.';
  static const reviewNotAllowed = 'Só quem comprou pode avaliar.';
  static const orderNotReceived = 'Você poderá avaliar quando receber o pedido.';
  static const cepFallback = 'Não conseguimos buscar a rua agora. Digite a rua e o setor.';

  // ----------------------------------------------------------------- onda 4 (007)
  static const addToCartFailed = 'Não foi possível adicionar ao carrinho.';
  static const totalChanged = 'Os valores mudaram. Confira o total antes de pagar.';
  static const cardRequired = 'Escolha um cartão e informe o código de segurança.';
  static const cardNotFound = 'Este cartão não está mais salvo. Escolha outro.';
  static const cartFull = 'Seu carrinho já tem 30 itens diferentes.';
  static const quantityLimit = 'Cada item pode ter no máximo 20 unidades.';
  static const invalidCustomization = 'Essa personalização não está disponível para este café. Confira as escolhas.';
  static const cartLineNotFound = 'Este item não está mais no carrinho.';
  static const cvvInvalid = 'Digite os 3 ou 4 números do verso do cartão.';
  static const chooseCard = 'Escolha um cartão salvo.';
  static const noSavedCard = 'Nenhum cartão salvo. Pague com Pix ou cadastre um cartão.';
  static const cardLimit = 'Você já tem 5 cartões. Remova um para adicionar outro.';
  static const cardDuplicate = 'Este cartão já está cadastrado.';
  static const unavailableInCart = 'Tire do carrinho o que está indisponível para continuar.';

  // ----------------------------------------------------------------- onda 4 (015, Pix)
  static const pixResult = 'Conferindo o pagamento…';
  static const pixAwaiting = 'Aguardando pagamento…';
  static const pixCopied = 'Código copiado!';
  static const pixCopyFailed = 'Não foi possível copiar. Toque e segure o código para copiar.';
  static const pixPending = 'Você tem um Pix aguardando pagamento';
  static const pixPendingMessage = 'Pague ou desista dele antes de fazer outro pedido.';
  static const pixExpired = 'O Pix expirou. Nenhum valor foi cobrado.';
  static const pixAlreadyPaid = 'Este Pix já foi pago.';
  static const pixNotFound = 'Não encontramos o Pix deste pedido.';

  // ----------------------------------------------------------------- onda 3 (006, 031)
  static const favoritesLoad = 'Buscando seus favoritos…';
  static const promotionsLoad = 'Buscando as promoções…';
  static const promotionProductsLoad = 'Separando os cafés da promoção…';
  static const couponSaveFailed = 'Não foi possível salvar o cupom. Tente de novo.';
  static const couponInvalid = 'Código inválido. Use só letras e números.';
  static const couponLocked = 'Muitas tentativas. Tente de novo mais tarde.';
  static const couponFailed = 'Não foi possível aplicar o cupom. Tente de novo.';
  static const couponNotFound = 'Cupom não encontrado.';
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
