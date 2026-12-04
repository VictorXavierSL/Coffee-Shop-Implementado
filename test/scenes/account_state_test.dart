import 'package:coffee_shop/app/inter_screens/error_catalog.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:coffee_shop/scenes/account_state/account_state_coordinator.dart';
import 'package:coffee_shop/scenes/account_state/account_state_view.dart';
import 'package:coffee_shop/scenes/account_state/account_state_view_model.dart';
import 'package:coffee_shop/scenes/login/login_coordinator.dart';
import 'package:coffee_shop/scenes/login/login_server.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements AccountStateCoordinator {
  final events = <String>[];
  @override
  void signedIn(User user) => events.add('signed_in:${user.username}');
  @override
  void goToLogin() => events.add('login');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
}

class _LoginCoordinator implements LoginCoordinator {
  @override
  void signedIn(User user) {}
  @override
  void openRegister() {}
  @override
  Future<String?> openRecovery(String identifier) async => null;
  @override
  void openDocument(LegalType type) {}
  @override
  Future<bool> authorize(AuthProvider provider) async => true;
  @override
  void showError(String message) {}
  @override
  void showInfo(String message) {}
}

const _review = ApiException(statusCode: 403, code: 'account_under_review', message: 'x');
ApiException _blocked(String reason) =>
    ApiException(statusCode: 403, code: 'account_suspended', message: 'x', details: {'reason': reason});

/// 030 T008: tela de perfil em análise e bloqueado.
void main() {
  tearDown(InterScreenEnvironment.reset);

  test('catálogo: as duas linhas abrem a tela da situação, com as animações da 030', () {
    final review = ErrorCatalog.resolve(_review);
    final blocked = ErrorCatalog.resolve(_blocked('x'));
    expect((review.kind, review.animationId), (InterScreenKind.accountState, StateAnimationId.accountReview));
    expect((blocked.kind, blocked.animationId), (InterScreenKind.accountState, StateAnimationId.accountBlocked));
  });

  test('bloqueado: motivo em texto, sem "Tentar de novo"; só "Voltar ao login"', () {
    final coordinator = _Coordinator();
    final vm = AccountStateViewModel(error: _blocked('Uso indevido de cupons'), coordinator: coordinator, retry: () async => throw _review);
    expect((vm.kind, vm.title, vm.reasonText), (AccountStateKind.blocked, 'Seu perfil foi bloqueado', 'Motivo: Uso indevido de cupons.'));
    expect(vm.canRetry, isFalse);
    vm.backToLogin();
    expect(coordinator.events, ['login']);
  });

  test('login no simulador: em análise abre a tela; "Tentar de novo" dá mais uma volta; ativa, entra', () async {
    final db = MockDatabase();
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(database: db, latency: Duration.zero), sessionStore: session);
    final auth = AuthRepository(api: api, sessionStore: session, vault: MemoryRememberVault());
    ApiException? refused;
    Future<User> Function()? again;
    InterScreenEnvironment.accountRefused = (e, {Future<User> Function()? retry}) {
      refused = e;
      again = retry;
    };
    final login = LoginViewModel(server: DefaultLoginServer(authRepository: auth), coordinator: _LoginCoordinator());
    login.onIdentifierChanged('cliente_analise');
    login.onPasswordChanged('123456');
    await login.submit();
    expect(refused?.code, 'account_under_review');
    expect(session.hasSession, isFalse);

    final coordinator = _Coordinator();
    final vm = AccountStateViewModel(error: refused!, coordinator: coordinator, retry: again);
    expect(vm.canRetry, isTrue);
    await vm.retry();
    expect((vm.animation, vm.playToken), (StateAnimationId.accountReviewRetry, 1));
    expect(coordinator.events, isEmpty);

    db.users.firstWhere((u) => u['id'] == 'u_cliente_analise')['status'] = 'active';
    await vm.retry();
    expect(coordinator.events, ['signed_in:cliente_analise']);
    login.dispose();
    vm.dispose();
  });

  testWidgets('tela bloqueada: motivo longo rola, texto puro, quadro final sem erro', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final reason = '<b>Uso indevido</b> ${'de cupons ' * 24}'.trim();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: AccountStateView(viewModel: AccountStateViewModel(error: _blocked(reason), coordinator: _Coordinator())),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('<b>Uso indevido</b>'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Voltar ao login'), 100);
    expect(find.text('Voltar ao login'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsNothing);
  });
}
