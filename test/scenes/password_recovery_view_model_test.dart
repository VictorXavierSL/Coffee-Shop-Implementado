import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_coordinator.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_server.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 005 US6, T061: o aviso da caixa só aparece com a rota de demonstração ligada (FR-023) e um
/// novo código só pode ser pedido depois de 60 s (FR-021).
class _Server implements PasswordRecoveryServer {
  _Server({this.inboxOn = true});
  final bool inboxOn;
  int requests = 0;

  @override
  Future<void> requestCode(String identifier) async => requests++;

  @override
  Future<void> reset({required String identifier, required String code, required String newPassword}) async {}

  @override
  Future<DemoMessage?> latestDemoMessage(String identifier) async => null;

  @override
  Future<bool> demoInboxAvailable(String identifier) async => inboxOn;
}

class _Coordinator implements PasswordRecoveryCoordinator {
  @override
  void done(String message) {}

  @override
  void back() {}

  @override
  Future<void> showDemoMessage(DemoMessage? message) async {}
}

class _Auth implements AuthRepository {
  _Auth(this.inboxError);
  final ApiException? inboxError;

  @override
  Future<List<DemoMessage>> demoInbox(String identifier) async {
    if (inboxError != null) throw inboxError!;
    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(InterScreenEnvironment.reset);

  group('aviso da caixa de demonstração (FR-023)', () {
    test('rota ligada: o aviso aparece depois do envio do código', () async {
      final vm = PasswordRecoveryViewModel(server: _Server(), coordinator: _Coordinator(), identifier: 'ana');
      expect(vm.inboxAvailable, isFalse);
      await vm.requestCode();
      expect(vm.inboxAvailable, isTrue);
      vm.dispose();
    });

    test('rota desligada (DEMO_MODE=false): o aviso não aparece', () async {
      final vm = PasswordRecoveryViewModel(
          server: _Server(inboxOn: false), coordinator: _Coordinator(), identifier: 'ana');
      await vm.requestCode();
      expect(vm.inboxAvailable, isFalse);
      vm.dispose();
    });

    test('servidor: 403 demo_disabled → desligada; outro erro não esconde o aviso', () async {
      Future<bool> check(ApiException? e) =>
          DefaultPasswordRecoveryServer(authRepository: _Auth(e)).demoInboxAvailable('ana');
      expect(await check(null), isTrue);
      expect(await check(const ApiException(statusCode: 403, code: 'demo_disabled', message: 'x')), isFalse);
      expect(await check(const ApiException(statusCode: 0, code: 'timeout', message: 'x')), isTrue);
    });
  });

  group('novo código só depois de 60 s (FR-021)', () {
    test('contagem no botão; antes dos 60 s "Pedir outro código" não faz nada', () async {
      var now = DateTime(2026, 12, 3, 10);
      final vm = PasswordRecoveryViewModel(
          server: _Server(), coordinator: _Coordinator(), identifier: 'ana', clock: () => now);
      expect(vm.canAskAgain, isTrue);
      await vm.requestCode();
      expect(vm.step, RecoveryStep.reset);
      expect(vm.resendSeconds, 60);
      expect(vm.canAskAgain, isFalse);
      expect(vm.askAgainLabel, 'Pedir outro código em 60s');

      now = now.add(const Duration(seconds: 18));
      expect(vm.resendSeconds, 42);
      vm.askAgain();
      expect(vm.step, RecoveryStep.reset, reason: 'antes dos 60 s continua no código');

      now = now.add(const Duration(seconds: 42));
      expect(vm.canAskAgain, isTrue);
      expect(vm.askAgainLabel, 'Pedir outro código');
      vm.askAgain();
      expect(vm.step, RecoveryStep.identify);
      expect(vm.identifier, 'ana', reason: 'o identificador continua preenchido');
      vm.dispose();
    });
  });
}
