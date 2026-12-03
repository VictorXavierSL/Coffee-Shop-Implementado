import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/inter_screens/controller_test.dart' show TestVm;

/// 021-A US3, T024: versão nova dos termos com o app aberto. O servidor responde
/// `403 terms_acceptance_required`; a tela de aceite abre por cima; aceitou → a tela de baixo
/// recarrega; "Agora não" → login.
const _termsRequired = ApiException(statusCode: 403, code: 'terms_acceptance_required', message: 'x');

void main() {
  tearDown(InterScreenEnvironment.reset);

  test('aceitou por cima → a ação é repetida e a Home recarrega', () async {
    var calls = 0;
    var sessionHook = 0;
    InterScreenEnvironment.reauthenticate = () async {
      sessionHook++;
      return true;
    };
    InterScreenEnvironment.acceptTerms = () async => true;
    final vm = TestVm();
    await vm.blocking(() async {
      calls++;
      if (calls == 1) throw _termsRequired;
      return 'cardápio';
    });
    await pumpEventQueue();
    expect(calls, 2);
    expect(vm.applied, ['cardápio']);
    expect(sessionHook, 0, reason: 'termos não abrem a tela de senha');
    expect(vm.actions, isEmpty);
  });

  test('"Agora não" (a tela fecha sem aceite) → login', () async {
    InterScreenEnvironment.acceptTerms = () async => false;
    final vm = TestVm();
    await vm.blocking(() async => throw _termsRequired);
    await pumpEventQueue();
    expect(vm.actions, [InterScreenAction.goLogin]);
    expect(vm.applied, isEmpty);
  });

  test('a barreira não vira tela de erro: nada fica por cima da Home', () async {
    InterScreenEnvironment.acceptTerms = () async => true;
    final vm = TestVm();
    await vm.blocking(() async => throw _termsRequired);
    expect(vm.interScreen, isNull);
  });
}
