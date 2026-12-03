import 'dart:io';

import 'package:coffee_shop/app/inter_screens/error_catalog.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

/// Códigos de erro do contrato 1.0.0, lidos das descrições das respostas do OpenAPI
/// (ex.: "422 invalid_item | invalid_size | …"), mais os do roteador (404/405).
Set<String> contractErrorCodes() {
  final yaml = File('packages/api_contract/openapi.yaml').readAsStringSync();
  final codes = <String>{'not_found', 'method_not_allowed'};
  final description = RegExp(r'description:\s*"(\d{3} [^"]*)"');
  final token = RegExp(r'(?:\d{3} |\| )([a-z][a-z_]+)');
  for (final d in description.allMatches(yaml)) {
    for (final t in token.allMatches(d.group(1)!)) {
      codes.add(t.group(1)!);
    }
  }
  return codes;
}

void main() {
  test('todo código de erro do contrato tem linha no catálogo (FR-006)', () {
    final codes = contractErrorCodes();
    expect(codes, containsAll(['invalid_credentials', 'account_locked', 'idempotency_key_reused', 'service_unavailable']));
    final missing = codes.where((c) => !ErrorCatalog.entries.containsKey(c)).toList();
    expect(missing, isEmpty, reason: 'sem linha no catálogo: $missing');
  });

  test('nenhum texto técnico nem "desligado" (FR-007, FR-015)', () {
    final technical = RegExp(r'\b[1-5]\d\d\b|HTTP|exception|stack|_', caseSensitive: false);
    for (final spec in ErrorCatalog.entries.values) {
      for (final text in [spec.title, spec.message ?? '']) {
        expect(technical.hasMatch(text), isFalse, reason: '${spec.code}: "$text"');
        if (spec.kind == InterScreenKind.serverDown || spec.kind == InterScreenKind.noInternet) {
          // FR-015 vale para os textos sobre o servidor.
          expect(text.toLowerCase(), isNot(contains('deslig')), reason: spec.code);
          expect(text.toLowerCase(), isNot(contains('caiu')), reason: spec.code);
        }
      }
    }
  });

  test('linhas da onda 1: tipo, animação e ação', () {
    InterScreenSpec r(ApiException e) => ErrorCatalog.resolve(e);
    expect(r(ApiException.noInternet).kind, InterScreenKind.noInternet);
    expect(r(ApiException.noInternet).animationId, StateAnimationId.noInternet);
    for (final e in [ApiException.network, ApiException.timeout,
        const ApiException(statusCode: 503, code: 'service_unavailable', message: '')]) {
      expect(r(e).kind, InterScreenKind.serverDown, reason: e.code);
      expect(r(e).animationId, StateAnimationId.serverDown);
      expect(r(e).action, InterScreenAction.retry);
    }
    expect(r(const ApiException(statusCode: 500, code: 'internal_error', message: '')).animationId,
        StateAnimationId.coffeeSpilled);
    expect(r(const ApiException(statusCode: 404, code: 'product_not_found', message: '')).action, InterScreenAction.goMenu);
    expect(r(const ApiException(statusCode: 422, code: 'product_unavailable', message: '')).animationId, StateAnimationId.cupEmpty);
    expect(r(const ApiException(statusCode: 404, code: 'order_not_found', message: '')).action, InterScreenAction.goHome);
    expect(r(const ApiException(statusCode: 401, code: 'unauthorized', message: '')).kind, InterScreenKind.sessionExpired);
    expect(r(const ApiException(statusCode: 422, code: 'invalid_payment_method', message: '')).title,
        'Escolha Pix ou cartão para pagar.');
    expect(r(const ApiException(statusCode: 422, code: 'idempotency_key_reused', message: '')).action, InterScreenAction.goCart);
  });

  test('conta bloqueada: minutos arredondados para cima', () {
    ApiException locked(int s) =>
        ApiException(statusCode: 429, code: 'account_locked', message: '', details: {'retryAfterSeconds': s});
    expect(ErrorCatalog.resolve(locked(900)).title, 'Muitas tentativas. Tente novamente em 15 minutos.');
    expect(ErrorCatalog.resolve(locked(61)).title, 'Muitas tentativas. Tente novamente em 2 minutos.');
    expect(ErrorCatalog.resolve(locked(30)).title, 'Muitas tentativas. Tente novamente em 1 minuto.');
  });

  test('limite por IP (too_many_attempts) usa a mesma mensagem do bloqueio, com os minutos (005 T058)', () {
    ApiException limited(int s) =>
        ApiException(statusCode: 429, code: 'too_many_attempts', message: '', details: {'retryAfterSeconds': s});
    ApiException locked(int s) =>
        ApiException(statusCode: 429, code: 'account_locked', message: '', details: {'retryAfterSeconds': s});
    for (final s in [900, 61, 30]) {
      expect(ErrorCatalog.resolve(limited(s)).title, ErrorCatalog.resolve(locked(s)).title);
    }
    expect(ErrorCatalog.resolve(limited(900)).kind, InterScreenKind.fieldError);
  });

  test('códigos da onda 2 ficam no campo; termos abrem o aceite por cima', () {
    InterScreenSpec r(String code) => ErrorCatalog.resolve(ApiException(statusCode: 400, code: code, message: ''));
    for (final code in ['email_taken', 'username_taken', 'invalid_grant', 'session_expired', 'invalid_code',
        'invalid_cep', 'cep_not_found', 'outside_service_area']) {
      expect(r(code).kind, InterScreenKind.fieldError, reason: code);
    }
    expect(r('terms_acceptance_required').kind, InterScreenKind.sessionExpired);
  });

  test('código desconhecido → erro inesperado (café derramado)', () {
    final spec = ErrorCatalog.resolve(const ApiException(statusCode: 418, code: 'teapot', message: 'x'));
    expect(spec.kind, InterScreenKind.unexpectedError);
    expect(spec.animationId, StateAnimationId.coffeeSpilled);
    expect(spec.title, 'Algo deu errado.');
  });
}
