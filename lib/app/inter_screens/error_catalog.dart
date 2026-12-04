import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';

import 'inter_screen_priority.dart';
import 'inter_screen_texts.dart';

/// Uma linha do catálogo (spec 004, data-model: InterScreenSpec).
@immutable
class InterScreenSpec {
  const InterScreenSpec({
    required this.code,
    required this.kind,
    required this.title,
    this.message,
    this.animationId,
    this.action = InterScreenAction.none,
  });

  /// Código do contrato ou situação do app (`timeout`, `network_error`, `no_internet`).
  final String code;
  final InterScreenKind kind;
  final StateAnimationId? animationId;
  final String title;
  final String? message;
  final InterScreenAction action;

  int get priority => kind.priority;

  InterScreenSpec copyWith(
          {String? title, String? message, InterScreenAction? action}) =>
      InterScreenSpec(
        code: code,
        kind: kind,
        animationId: animationId,
        title: title ?? this.title,
        message: message ?? this.message,
        action: action ?? this.action,
      );
}

/// Catálogo de erros previstos das ondas 1 e 2 (spec 004 FR-005, FR-006 e research B6).
///
/// As linhas das outras specs (005…030) entram nas ondas delas, com o mesmo mecanismo.
abstract final class ErrorCatalog {
  static const noInternet = InterScreenSpec(
    code: 'no_internet',
    kind: InterScreenKind.noInternet,
    animationId: StateAnimationId.noInternet,
    title: InterScreenTexts.noInternetTitle,
    message: InterScreenTexts.noInternetMessage,
    action: InterScreenAction.retry,
  );

  static InterScreenSpec _serverDown(String code) => InterScreenSpec(
        code: code,
        kind: InterScreenKind.serverDown,
        animationId: StateAnimationId.serverDown,
        title: InterScreenTexts.serverDownTitle,
        message: InterScreenTexts.serverDownMessage,
        action: InterScreenAction.retry,
      );

  static InterScreenSpec _unexpected(String code,
          {InterScreenAction action = InterScreenAction.retry}) =>
      InterScreenSpec(
        code: code,
        kind: InterScreenKind.unexpectedError,
        animationId: StateAnimationId.coffeeSpilled,
        title: InterScreenTexts.unexpectedTitle,
        message: InterScreenTexts.unexpectedMessage,
        action: action,
      );

  static InterScreenSpec _field(
          String code, InterScreenKind kind, String title) =>
      InterScreenSpec(code: code, kind: kind, title: title);

  /// Erro não previsto → café derramado com "Tentar novamente".
  static final unexpectedError = _unexpected('unexpected_error');

  /// Código → linha. Todo código de erro do contrato 1.0.0 tem entrada (FR-006, testado).
  static final Map<String, InterScreenSpec> entries = {
    'no_internet': noInternet,
    'network_error': _serverDown('network_error'),
    'timeout': _serverDown('timeout'),
    'service_unavailable': _serverDown('service_unavailable'),
    'unauthorized': _field('unauthorized', InterScreenKind.sessionExpired,
            InterScreenTexts.sessionExpired)
        .copyWith(action: InterScreenAction.goLogin),
    'invalid_credentials': _field('invalid_credentials',
        InterScreenKind.fieldError, InterScreenTexts.invalidCredentials),
    'account_locked': _field('account_locked', InterScreenKind.fieldError,
        InterScreenTexts.accountLocked(null)),
    'validation_error': _field('validation_error', InterScreenKind.fieldError,
        InterScreenTexts.validation),
    'product_not_found': const InterScreenSpec(
      code: 'product_not_found',
      kind: InterScreenKind.unavailable,
      animationId: StateAnimationId.cupEmpty,
      title: InterScreenTexts.productUnavailable,
      message: InterScreenTexts.productUnavailableMessage,
      action: InterScreenAction.goMenu,
    ),
    'product_unavailable': const InterScreenSpec(
      code: 'product_unavailable',
      kind: InterScreenKind.unavailable,
      animationId: StateAnimationId.cupEmpty,
      title: InterScreenTexts.productUnavailable,
      message: InterScreenTexts.productUnavailableMessage,
      action: InterScreenAction.goMenu,
    ),
    'not_found': const InterScreenSpec(
      code: 'not_found',
      kind: InterScreenKind.notFound,
      animationId: StateAnimationId.cupEmpty,
      title: InterScreenTexts.pageNotFound,
      message: InterScreenTexts.notFoundMessage,
      action: InterScreenAction.goHome,
    ),
    'order_not_found': const InterScreenSpec(
      code: 'order_not_found',
      kind: InterScreenKind.notFound,
      animationId: StateAnimationId.cupEmpty,
      title: InterScreenTexts.orderNotFound,
      message: InterScreenTexts.notFoundMessage,
      action: InterScreenAction.goHome,
    ),
    'empty_cart': _field('empty_cart', InterScreenKind.inlineMessage,
            InterScreenTexts.emptyCart)
        .copyWith(action: InterScreenAction.goMenu),
    'invalid_item': _field('invalid_item', InterScreenKind.inlineMessage,
        InterScreenTexts.invalidItem),
    'invalid_size': _field('invalid_size', InterScreenKind.inlineMessage,
        InterScreenTexts.invalidItem),
    'address_required': _field('address_required',
        InterScreenKind.inlineMessage, InterScreenTexts.addressRequired),
    'invalid_payment_method': _field('invalid_payment_method',
        InterScreenKind.inlineMessage, InterScreenTexts.invalidPaymentMethod),
    'demo_disabled': _field('demo_disabled', InterScreenKind.inlineMessage,
        InterScreenTexts.demoDisabled),
    'internal_error': _unexpected('internal_error'),
    'method_not_allowed': _unexpected('method_not_allowed'),
    'payload_too_large': _unexpected('payload_too_large'),
    'unsupported_media_type': _unexpected('unsupported_media_type'),
    'idempotency_key_reused':
        _unexpected('idempotency_key_reused', action: InterScreenAction.goCart),
    // Onda 2 (005, 021-A, 014-A): erros de formulário ficam na cena; sessão e termos abrem a
    // tela por cima (InterScreenEnvironment.reauthenticate / acceptTerms).
    'too_many_attempts': _field('too_many_attempts', InterScreenKind.fieldError, InterScreenTexts.accountLocked(null)),
    'email_taken': _field('email_taken', InterScreenKind.fieldError, InterScreenTexts.emailTaken),
    'username_taken': _field('username_taken', InterScreenKind.fieldError, InterScreenTexts.usernameTaken),
    'terms_outdated': _field('terms_outdated', InterScreenKind.inlineMessage, InterScreenTexts.termsOutdated),
    'terms_acceptance_required': _field(
            'terms_acceptance_required', InterScreenKind.sessionExpired, InterScreenTexts.termsRequired)
        .copyWith(action: InterScreenAction.goLogin),
    // Onda 7 (024): conta ADM ou entregador só entra com senha; rota de ADM sem o papel volta ao login.
    'staff_password_only':
        _field('staff_password_only', InterScreenKind.inlineMessage, InterScreenTexts.staffPasswordOnly(codeSent: false)),
    'forbidden': _field('forbidden', InterScreenKind.inlineMessage, InterScreenTexts.forbidden),
    // Onda 7 (028): painel do entregador e a designação pelo ADM (mensagem curta na tela).
    'already_taken': _field('already_taken', InterScreenKind.inlineMessage, InterScreenTexts.alreadyTaken),
    'courier_limit': _field('courier_limit', InterScreenKind.inlineMessage, InterScreenTexts.courierLimit),
    'trip_started': _field('trip_started', InterScreenKind.inlineMessage, InterScreenTexts.tripStarted),
    'nothing_to_start': _field('nothing_to_start', InterScreenKind.inlineMessage, InterScreenTexts.nothingToStart),
    'invalid_transition': _field('invalid_transition', InterScreenKind.inlineMessage, InterScreenTexts.invalidTransition),
    'courier_inactive': _field('courier_inactive', InterScreenKind.inlineMessage, InterScreenTexts.courierInactive),
    // Onda 7 (029): chat da entrega.
    'chat_not_open': _field('chat_not_open', InterScreenKind.inlineMessage, InterScreenTexts.chatNotOpen),
    'chat_rate_limited': _field('chat_rate_limited', InterScreenKind.inlineMessage, InterScreenTexts.chatRateLimited),
    // Onda 7 (030): perfil em análise ou bloqueado; a tela própria abre pelo `accountRefused`.
    'account_under_review': const InterScreenSpec(
      code: 'account_under_review',
      kind: InterScreenKind.accountState,
      animationId: StateAnimationId.accountReview,
      title: InterScreenTexts.accountReviewTitle,
      message: InterScreenTexts.accountReviewMessage,
      action: InterScreenAction.goLogin,
    ),
    'account_suspended': const InterScreenSpec(
      code: 'account_suspended',
      kind: InterScreenKind.accountState,
      animationId: StateAnimationId.accountBlocked,
      title: InterScreenTexts.accountBlockedTitle,
      message: InterScreenTexts.accountBlockedHelp,
      action: InterScreenAction.goLogin,
    ),
    'reauth_required': _field('reauth_required', InterScreenKind.fieldError, InterScreenTexts.reauthRequired),
    'invalid_grant': _field('invalid_grant', InterScreenKind.fieldError, InterScreenTexts.invalidGrant),
    'remembered_not_found':
        _field('remembered_not_found', InterScreenKind.inlineMessage, InterScreenTexts.rememberedNotFound),
    'session_expired': _field('session_expired', InterScreenKind.fieldError, InterScreenTexts.sessionEnded),
    'invalid_code': _field('invalid_code', InterScreenKind.fieldError, InterScreenTexts.invalidCode),
    'cep_not_found': _field('cep_not_found', InterScreenKind.fieldError, InterScreenTexts.cepNotFound),
    'invalid_cep': _field('invalid_cep', InterScreenKind.fieldError, InterScreenTexts.invalidCep),
    'outside_service_area':
        _field('outside_service_area', InterScreenKind.fieldError, InterScreenTexts.outsideServiceArea),
    // Onda 5 (014-B): pino num ponto sem caminho; aviso no passo do mapa.
    'no_route': _field('no_route', InterScreenKind.fieldError, InterScreenTexts.noRoute),
    // Onda 5 (016): ação que não vale mais para o pedido; aviso e a tela é relida.
    'invalid_order_state': _field('invalid_order_state', InterScreenKind.inlineMessage, InterScreenTexts.invalidOrderState),
    // Onda 5 (017): aviso no detalhamento.
    'cancel_not_allowed': _field('cancel_not_allowed', InterScreenKind.inlineMessage, InterScreenTexts.cancelNotAllowed),
    'refund_not_available': _field('refund_not_available', InterScreenKind.inlineMessage, InterScreenTexts.refundNotAvailable),
    'receipt_not_available': _field('receipt_not_available', InterScreenKind.inlineMessage, InterScreenTexts.receiptNotAvailable),
    'invoice_not_ready': _field('invoice_not_ready', InterScreenKind.inlineMessage, InterScreenTexts.invoiceNotReady),
    'review_not_allowed': _field('review_not_allowed', InterScreenKind.inlineMessage, InterScreenTexts.reviewNotAllowed),
    'order_not_received': _field('order_not_received', InterScreenKind.inlineMessage, InterScreenTexts.orderNotReceived),
    'notification_not_found':
        _field('notification_not_found', InterScreenKind.inlineMessage, InterScreenTexts.notificationNotFound), // 020
    // Onda 4 (007): avisos na própria tela do pedido ou do painel (research R11).
    'total_changed': _field('total_changed', InterScreenKind.inlineMessage, InterScreenTexts.totalChanged),
    'card_required': _field('card_required', InterScreenKind.fieldError, InterScreenTexts.cardRequired),
    'card_not_found': _field('card_not_found', InterScreenKind.inlineMessage, InterScreenTexts.cardNotFound),
    'cart_full': _field('cart_full', InterScreenKind.inlineMessage, InterScreenTexts.cartFull),
    'quantity_limit': _field('quantity_limit', InterScreenKind.inlineMessage, InterScreenTexts.quantityLimit),
    'cart_line_not_found':
        _field('cart_line_not_found', InterScreenKind.inlineMessage, InterScreenTexts.cartLineNotFound),
    // Onda 4 (011-A, cadastro de cartão).
    'card_duplicate': _field('card_duplicate', InterScreenKind.inlineMessage, InterScreenTexts.cardDuplicate),
    'card_limit': _field('card_limit', InterScreenKind.inlineMessage, InterScreenTexts.cardLimit),
    // Onda 4 (022-A, cupons): a mensagem de cada recusa vem do servidor (FR-007), no campo da folha.
    'coupon_not_found': _field('coupon_not_found', InterScreenKind.fieldError, InterScreenTexts.couponNotFound),
    'coupon_expired': _field('coupon_expired', InterScreenKind.fieldError, 'Este cupom expirou.'),
    'coupon_already_used': _field('coupon_already_used', InterScreenKind.fieldError, 'Você já usou este cupom.'),
    'coupon_not_started':
        _field('coupon_not_started', InterScreenKind.fieldError, 'Este cupom ainda não começou a valer.'),
    'coupon_min_not_met':
        _field('coupon_min_not_met', InterScreenKind.fieldError, 'O pedido não chegou ao valor mínimo do cupom.'),
    'coupon_no_products':
        _field('coupon_no_products', InterScreenKind.fieldError, 'Nenhum café do carrinho participa deste cupom.'),
    'promotion_not_found':
        _field('promotion_not_found', InterScreenKind.inlineMessage, 'Esta promoção não está mais valendo.'),
    // Onda 4 (023, personalização).
    'invalid_customization':
        _field('invalid_customization', InterScreenKind.inlineMessage, InterScreenTexts.invalidCustomization),
    // Onda 4 (015, Pix).
    'pending_payment': _field('pending_payment', InterScreenKind.inlineMessage, InterScreenTexts.pixPending),
    'pix_expired': _field('pix_expired', InterScreenKind.inlineMessage, InterScreenTexts.pixExpired),
    'pix_already_paid': _field('pix_already_paid', InterScreenKind.inlineMessage, InterScreenTexts.pixAlreadyPaid),
    'pix_not_found': _field('pix_not_found', InterScreenKind.inlineMessage, InterScreenTexts.pixNotFound),
    'pix_not_awaiting': _field('pix_not_awaiting', InterScreenKind.inlineMessage, 'Este Pix não está mais aguardando pagamento.'),
    'pix_not_renewable':
        _field('pix_not_renewable', InterScreenKind.inlineMessage, 'Este Pix não pode ser gerado de novo. Volte ao carrinho.'),
  };

  /// A linha do erro. `5xx` sem código conhecido → fora do ar; desconhecido → erro inesperado.
  static InterScreenSpec resolve(ApiException error) {
    if (error.code == 'account_locked' || error.code == 'too_many_attempts') {
      return entries[error.code]!.copyWith(title: InterScreenTexts.accountLocked(error.retryAfterSeconds));
    }
    if (error.code == 'staff_password_only') {
      return entries[error.code]!
          .copyWith(title: InterScreenTexts.staffPasswordOnly(
              codeSent: error.details?['codeSent'] == true, role: error.details?['role'] as String?));
    }
    final entry = entries[error.code];
    if (entry != null) return entry;
    if (error.isServerDown) return _serverDown(error.code);
    return unexpectedError;
  }
}
