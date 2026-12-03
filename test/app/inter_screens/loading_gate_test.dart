import 'dart:async';

import 'package:coffee_shop/app/inter_screens/loading_gate.dart';
import 'package:flutter_test/flutter_test.dart';

/// FR-003: não aparece antes de 300 ms; quando aparece, fica pelo menos 600 ms.
/// O relógio é o do `testWidgets` (fake async).
void main() {
  const gate = LoadingGate();

  testWidgets('resposta em 299 ms: o loading não aparece', (tester) async {
    final events = <bool>[];
    final c = Completer<int>();
    final result = gate.run(() => c.future, events.add);
    await tester.pump(const Duration(milliseconds: 299));
    c.complete(1);
    await tester.pump();
    expect(events, isEmpty);
    expect(await result, 1);
  });

  testWidgets('resposta em 301 ms: aparece e fica 600 ms antes do resultado', (tester) async {
    final events = <bool>[];
    final c = Completer<int>();
    int? value;
    unawaited(gate.run(() => c.future, events.add).then((v) => value = v));
    await tester.pump(const Duration(milliseconds: 301));
    expect(events, [true]);
    c.complete(7);
    await tester.pump();
    expect(value, isNull, reason: 'ainda dentro dos 600 ms');
    await tester.pump(const Duration(milliseconds: 597)); // 898 ms
    expect(value, isNull);
    await tester.pump(const Duration(milliseconds: 3)); // 901 ms
    expect(events, [true, false]);
    expect(value, 7);
  });

  testWidgets('espera de 600 ms: some logo depois do mínimo', (tester) async {
    final events = <bool>[];
    var done = false;
    unawaited(gate.run(() => Future<void>.delayed(const Duration(milliseconds: 600)), events.add).then((_) => done = true));
    await tester.pump(const Duration(milliseconds: 600));
    expect(events, [true]);
    expect(done, isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(done, isTrue);
    expect(events, [true, false]);
  });

  testWidgets('erro dentro do mínimo espera os 600 ms (sem sobreposição)', (tester) async {
    final events = <bool>[];
    Object? error;
    unawaited(gate.run<void>(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      throw StateError('x');
    }, events.add).catchError((Object e) => error = e));
    await tester.pump(const Duration(milliseconds: 401));
    expect(error, isNull);
    await tester.pump(const Duration(milliseconds: 500));
    expect(error, isA<StateError>());
    expect(events, [true, false]);
  });
}
