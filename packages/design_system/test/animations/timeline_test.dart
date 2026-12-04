import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('marcos ordenados e dentro da duração, em todos os ids', () {
    for (final id in StateAnimationId.values) {
      final t = id.timeline;
      expect(t.durationMs, greaterThan(0), reason: id.key);
      var last = 0;
      for (final m in t.marks) {
        expect(m.ms, inInclusiveRange(0, t.durationMs), reason: '${id.key} ${m.name}');
        expect(m.ms, greaterThanOrEqualTo(last), reason: '${id.key} ${m.name} fora de ordem');
        last = m.ms;
      }
      expect(t.loops, id == StateAnimationId.coffeeSteaming, reason: 'só o loading fica em laço');
    }
  });

  test('tempos iguais aos da 012 FR-014', () {
    List<int> ms(StateAnimationId id) => [for (final m in id.timeline.marks) m.ms];
    expect(StateAnimationId.serverDown.timeline.durationMs, 2400);
    expect(ms(StateAnimationId.serverDown), [0, 1000, 1350, 1460, 1540, 1710, 1780, 1970, 2010, 2400]);
    expect(ms(StateAnimationId.coffeeSpilled), [0, 1152, 1440, 1620, 1728, 2592]);
    expect(StateAnimationId.paymentSuccess.timeline.msOf('screen_full'), 1500);
    expect(StateAnimationId.paymentSuccess.timeline.msOf('check_starts'), 1750);
    expect(ms(StateAnimationId.paymentFailure).sublist(2, 4), [1750, 1950]);
    expect(ms(StateAnimationId.noInternet), [0, 1000, 1600, 2200]);
    expect(ms(StateAnimationId.noInternetReturn), [0, 200, 400, 900, 1250, 3150]);
    expect(ms(StateAnimationId.serverDownRecover), [0, 700, 750, 850, 920, 1000, 1300, 3200]);
    expect(ms(StateAnimationId.serverDownRetryFail), [300, 400, 600, 700, 760, 900]);
    expect(ms(StateAnimationId.coffeeSpilledRecover), [0, 500, 1000, 1000, 2900]);
    expect(ms(StateAnimationId.coffeeSpilledRetryFail), [0, 560, 800, 992, 1200, 1600]);
    expect(ms(StateAnimationId.cupEmptyRecover), [0, 900, 900, 2800]);
    expect(StateAnimationId.coffeePass.timeline.durationMs, 1900);
    expect(StateAnimationId.coffeeSteaming.timeline.durationMs, 2800);
    expect(paymentExitTimeline.durationMs, 800);
    expect(ms(StateAnimationId.deliveryAtDoor), [0, 750, 950, 1900]); // 016 R7
    expect(ms(StateAnimationId.orderCancelled), [0, 600, 900, 1800, 2000]); // 017 R7
    expect(ms(StateAnimationId.accountReview), [0, 400, 1000, 1600, 1800]); // 030 R4
    expect(ms(StateAnimationId.accountReviewRetry), [0, 600]);
    expect(ms(StateAnimationId.accountBlocked), [0, 300, 500, 1300, 1400]);
  });

  test('o café passa por 1900 ms em todas as recuperações', () {
    for (final id in [
      StateAnimationId.coffeeSpilledRecover,
      StateAnimationId.serverDownRecover,
      StateAnimationId.cupEmptyRecover,
      StateAnimationId.noInternetReturn,
    ]) {
      final t = id.timeline;
      expect(t.durationMs - t.msOf('pass_starts'), 1900, reason: id.key);
    }
  });

  test('intervalBetween usa os marcos', () {
    final i = StateAnimationId.serverDown.timeline.intervalBetween('fall_starts', 'cup_hits');
    expect(i.begin, 0);
    expect(i.end, closeTo(1000 / 2400, 1e-9));
  });

  group('registro', () {
    tearDown(StateAnimationRegistry.instance.resetToDefaults);

    testWidgets('cada id constrói nos dois temas, do início ao fim', (tester) async {
      for (final dark in [false, true]) {
        for (final id in StateAnimationId.values) {
          await tester.pumpWidget(themed(Center(child: StateAnimationView(id: id, dimension: 200)), dark: dark));
          await tester.pump(id.timeline.duration ~/ 2);
          await tester.pump(id.timeline.duration);
          expect(tester.takeException(), isNull, reason: id.key);
        }
      }
    });

    testWidgets('sem builder → ilustração estática; sem ela → ícone', (tester) async {
      final registry = StateAnimationRegistry.instance..unregister(StateAnimationId.coffeeSpilled);
      expect(registry.hasBuilder(StateAnimationId.coffeeSpilled), isFalse);
      await tester.pumpWidget(themed(const StateAnimationView(id: StateAnimationId.coffeeSpilled, dimension: 120)));
      expect(find.byType(CustomPaint), findsWidgets);

      registry.unregister(StateAnimationId.coffeeSpilled, alsoStatic: true);
      await tester.pumpWidget(themed(const StateAnimationView(id: StateAnimationId.coffeeSpilled, dimension: 120, playToken: 1)));
      expect(find.byIcon(Icons.local_cafe_outlined), findsOneWidget);
    });

    testWidgets('marcos são avisados na ordem, uma vez cada', (tester) async {
      final marks = <String>[];
      await tester.pumpWidget(themed(StateAnimationView(id: StateAnimationId.serverDownRetryFail, dimension: 100, onMark: marks.add)));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(marks, ['try_1', 'try_2', 'zap_1', 'zap_2', 'zap_3', 'sign_off']);
    });

    testWidgets('reduzir movimento mostra o quadro final direto', (tester) async {
      double? seen;
      StateAnimationRegistry.instance.register(StateAnimationId.serverDown, (context, ms) {
        seen = ms;
        return const SizedBox();
      });
      await tester.pumpWidget(themed(const StateAnimationView(id: StateAnimationId.serverDown, dimension: 100), reduceMotion: true));
      expect(seen, 2400);
    });
  });
}
