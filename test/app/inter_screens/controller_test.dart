import 'dart:async';
import 'dart:math';

import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:coffee_shop/app/safe_change_notifier.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

/// ViewModel mínima com o mixin, para testar o controller sozinho.
class TestVm extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  final actions = <InterScreenAction>[];
  final applied = <Object?>[];

  @override
  void onInterScreenAction(InterScreenAction action) => actions.add(action);

  Future<ApiException?> blocking(Future<Object?> Function() fetch, {bool isRead = true}) =>
      runBlocking('Carregando…', fetch, applied.add, isRead: isRead);

  Future<ApiException?> compact(Future<Object?> Function() fetch) => runCompact('area', fetch, applied.add);

  void navigateAfter(VoidCallback go) => afterRecovery(go);

  Future<ApiException?> runBlockingForTest(Future<Object?> Function() fetch, void Function(Object?) apply) =>
      runBlocking('Carregando…', fetch, apply);
}

class FixedRandom implements Random {
  FixedRandom(this.value);
  double value;

  @override
  double nextDouble() => value;

  @override
  bool nextBool() => false;

  @override
  int nextInt(int max) => 0;
}

Future<Object?> fails(ApiException e) async => throw e;

void main() {
  late TestVm vm;

  setUp(() => vm = TestVm());
  tearDown(InterScreenEnvironment.reset);

  group('prioridade e não empilhar (FR-008, FR-009)', () {
    test('um de menor prioridade não substitui o atual; um de maior substitui', () async {
      await vm.blocking(() => fails(networkDown));
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);
      await vm.blocking(() => fails(const ApiException(statusCode: 404, code: 'order_not_found', message: '')));
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);
      await vm.blocking(() => fails(noInternet));
      expect(vm.interScreen!.kind, InterScreenKind.noInternet);
    });

    test('várias falhas iguais → uma tela só, com uma ação para repetir', () async {
      for (var i = 0; i < 3; i++) {
        await vm.blocking(() => fails(serverError));
      }
      expect(vm.interScreen!.kind, InterScreenKind.unexpectedError);
      expect(vm.interScreenState!.kind, StateViewKind.error);
    });

    test('fora do ar → "Tentar novamente" responde 401 → vai ao login', () async {
      var expired = false;
      await vm.blocking(() async {
        if (expired) throw unauthorized;
        throw networkDown;
      });
      await vm.compact(() => fails(unauthorized));
      expect(vm.actions, isEmpty, reason: 'fora do ar tem prioridade sobre sessão expirada');
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);

      expired = true;
      expect(await vm.retry(), isFalse);
      expect(vm.actions, [InterScreenAction.goLogin]);
    });

    test('erro de campo volta para a cena, sem tela inteira', () async {
      final e = await vm.blocking(() => fails(invalidCredentials));
      expect(e, invalidCredentials);
      expect(vm.interScreen, isNull);
    });
  });

  group('recuperação (FR-010, FR-014)', () {
    test('retry deu certo: aplica por baixo e só some no recovered()', () async {
      var fail = true;
      await vm.blocking(() async {
        if (fail) throw networkDown;
        return 'dados';
      });
      fail = false;
      expect(await vm.retry(), isTrue);
      expect(vm.applied, ['dados']);
      expect(vm.interScreen, isNotNull, reason: 'a tela fica até o café cobrir');
      vm.recovered();
      expect(vm.interScreen, isNull);
    });

    test('navegação depois da repetição espera o café cobrir', () async {
      final events = <String>[];
      var fail = true;
      await vm.runBlockingForTest(() async {
        if (fail) throw networkDown;
        return 1;
      }, (_) => vm.navigateAfter(() => events.add('home')));
      fail = false;
      await vm.retry();
      expect(events, isEmpty);
      vm.recovered();
      expect(events, ['home']);
    });

    test('retry falhou com o mesmo erro: false e mesma tela', () async {
      await vm.blocking(() => fails(networkDown));
      expect(await vm.retry(), isFalse);
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);
    });

    test('retry falhou com outro erro: troca pela prioridade', () async {
      var e = networkDown;
      await vm.blocking(() => fails(e));
      e = noInternet;
      expect(await vm.retry(), isFalse);
      expect(vm.interScreen!.kind, InterScreenKind.noInternet);
    });

    test('destino seguro: "Voltar ao cardápio" chama a ação da cena', () async {
      await vm.blocking(() => fails(const ApiException(statusCode: 404, code: 'product_not_found', message: '')));
      final state = vm.interScreenState!;
      expect(state.kind, StateViewKind.unavailable);
      state.onRecovered!();
      expect(vm.actions, [InterScreenAction.goMenu]);
      expect(vm.interScreen, isNull);
    });
  });

  group('toque duplo e respostas tardias (research B8)', () {
    test('toque duplo não dispara a ação de novo', () async {
      final c = Completer<Object?>();
      var calls = 0;
      final first = vm.blocking(() {
        calls++;
        return c.future;
      });
      await vm.blocking(() async {
        calls++;
        return null;
      });
      c.complete('ok');
      await first;
      expect(calls, 1);
    });

    test('resposta de uma ação substituída é descartada', () async {
      final slow = Completer<Object?>();
      final first = vm.compact(() => slow.future);
      await vm.compact(() async => 'nova');
      slow.complete('velha');
      await first;
      expect(vm.applied, ['nova']);
    });

    test('resposta depois do dispose é descartada', () async {
      final slow = Completer<Object?>();
      final pending = vm.compact(() => slow.future);
      vm.dispose();
      slow.complete('tarde');
      await pending;
      expect(vm.applied, isEmpty);
    });
  });

  group('sem internet: consultas espaçadas (research B3)', () {
    test('esperas 3, 6, 12 e depois 15 s, dentro de ±20 %', () {
      for (final r in [0.0, 0.5, 0.999]) {
        InterScreenEnvironment.random = FixedRandom(r);
        final factor = 0.8 + 0.4 * r;
        for (final (attempt, seconds) in [(0, 3), (1, 6), (2, 12), (3, 15), (7, 15)]) {
          final d = vm.nextPollDelay(attempt).inMilliseconds;
          expect(d, closeTo(seconds * 1000 * factor, 1), reason: 'tentativa $attempt');
          expect(d, inInclusiveRange(seconds * 800, seconds * 1200));
        }
      }
    });

    testWidgets('consulta em ~3 s e depois ~6 s; a rede volta e a leitura repete sozinha', (tester) async {
      InterScreenEnvironment.random = FixedRandom(0.5); // sem variação
      var probes = 0;
      var online = false;
      InterScreenEnvironment.probe = () async {
        probes++;
        if (!online) throw noInternet;
      };
      var fetches = 0;
      await vm.blocking(() async {
        fetches++;
        if (!online) throw noInternet;
        return 'cardápio';
      });
      expect(vm.interScreen!.kind, InterScreenKind.noInternet);

      await tester.pump(const Duration(milliseconds: 2900));
      expect(probes, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(probes, 1);
      await tester.pump(const Duration(milliseconds: 5800)); // 8,9 s
      expect(probes, 1);
      online = true;
      await tester.pump(const Duration(milliseconds: 200)); // 9,1 s
      expect(probes, 2);
      expect(fetches, 2, reason: 'a leitura repetiu sozinha');
      expect(vm.applied, ['cardápio']);
      expect(vm.interScreenState!.networkRestored, isTrue);
      vm.recovered();
      expect(vm.interScreen, isNull);
      vm.dispose();
    });

    testWidgets('evento online antecipa a consulta', (tester) async {
      final events = StreamController<void>.broadcast();
      InterScreenEnvironment.onlineEvents = () => events.stream;
      var probes = 0;
      InterScreenEnvironment.probe = () async {
        probes++;
        throw noInternet;
      };
      await vm.blocking(() => fails(noInternet));
      events.add(null);
      await tester.pump();
      expect(probes, 1);
      vm.dispose();
      await events.close();
    });

    testWidgets('envio (escrita) não repete sozinho quando a rede volta', (tester) async {
      InterScreenEnvironment.random = FixedRandom(0.5);
      InterScreenEnvironment.probe = () async {};
      var sends = 0;
      await vm.blocking(() async {
        sends++;
        throw noInternet;
      }, isRead: false);
      await tester.pump(const Duration(seconds: 4));
      expect(sends, 1);
      expect(vm.interScreenState!.networkRestored, isTrue);
      vm.dispose();
    });

    testWidgets('a rede voltou mas o servidor não responde → fora do ar', (tester) async {
      InterScreenEnvironment.random = FixedRandom(0.5);
      InterScreenEnvironment.probe = () async => throw networkDown;
      await vm.blocking(() => fails(noInternet));
      await tester.pump(const Duration(seconds: 4));
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);
      vm.dispose();
    });
  });
}

