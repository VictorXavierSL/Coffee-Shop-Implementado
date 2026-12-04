import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:coffee_shop/app/session_expired.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/inter_screens/controller_test.dart' show TestVm;
import '../helpers/fakes.dart';

/// 005 US5, T038: `401` no meio do uso. Com conta lembrada, a tela de senha (ou a folha do
/// Google/Apple) abre por cima; ao entrar, a ação da tela de baixo é repetida. Sem conta lembrada
/// ou cancelando → login completo.
RememberedAccount _account(AuthProvider provider) => RememberedAccount(
      name: 'Ana Souza',
      initials: 'AS',
      loginHint: 'ana',
      provider: provider,
      sessionActive: false,
    );

void main() {
  tearDown(InterScreenEnvironment.reset);

  group('controlador', () {
    test('entrou de novo pela tela por cima → a ação é repetida e a tela recarrega', () async {
      var calls = 0;
      var hooks = 0;
      InterScreenEnvironment.reauthenticate = () async {
        hooks++;
        return true;
      };
      final vm = TestVm();
      await vm.blocking(() async {
        calls++;
        if (calls == 1) throw unauthorized;
        return 'cardápio';
      });
      await pumpEventQueue();
      expect(hooks, 1);
      expect(calls, 2);
      expect(vm.applied, ['cardápio']);
      expect(vm.actions, isEmpty, reason: 'não foi ao login');
    });

    test('cancelou ou não há conta lembrada → login completo', () async {
      InterScreenEnvironment.reauthenticate = () async => false;
      final vm = TestVm();
      await vm.blocking(() async => throw unauthorized);
      await pumpEventQueue();
      expect(vm.actions, [InterScreenAction.goLogin]);
    });

    test('sem gancho instalado → login completo, como na onda 1', () async {
      final vm = TestVm();
      await vm.blocking(() async => throw unauthorized);
      expect(vm.actions, [InterScreenAction.goLogin]);
    });

    test('várias chamadas com 401 ao mesmo tempo abrem uma tela só', () async {
      var hooks = 0;
      var signedIn = false;
      InterScreenEnvironment.reauthenticate = () async {
        hooks++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        signedIn = true;
        return true;
      };
      Future<Object?> load() async {
        if (!signedIn) throw unauthorized;
        return 'ok';
      }

      final a = TestVm();
      final b = TestVm();
      await Future.wait([a.blocking(load), b.blocking(load)]);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(hooks, 1);
      expect(a.applied, ['ok']);
      expect(b.applied, ['ok']);
    });
  });

  group('qual tela abre por cima (FR-017)', () {
    test('conta com senha → tela de senha', () async {
      final events = <String>[];
      final ok = await reauthenticateWith(
        _account(AuthProvider.password),
        authorize: (p) async {
          events.add('sheet');
          return true;
        },
        external: (p) async => events.add('external'),
        askPassword: () async {
          events.add('password');
          return true;
        },
      );
      expect(ok, isTrue);
      expect(events, ['password']);
    });

    test('conta Google → folha do provedor e external, sem tela de senha', () async {
      final events = <String>[];
      final ok = await reauthenticateWith(
        _account(AuthProvider.google),
        authorize: (p) async {
          events.add('sheet:${p.apiValue}');
          return true;
        },
        external: (p) async => events.add('external:${p.apiValue}'),
        askPassword: () async {
          events.add('password');
          return true;
        },
      );
      expect(ok, isTrue);
      expect(events, ['sheet:google', 'external:google']);
    });

    test('folha cancelada ou external recusado → false (login completo)', () async {
      expect(
          await reauthenticateWith(_account(AuthProvider.apple),
              authorize: (_) async => false, external: (_) async => null, askPassword: () async => true),
          isFalse);
      expect(
          await reauthenticateWith(_account(AuthProvider.apple),
              authorize: (_) async => true,
              external: (_) async => throw const ApiException(statusCode: 401, code: 'invalid_grant', message: 'x'),
              askPassword: () async => true),
          isFalse);
    });
  });
}
