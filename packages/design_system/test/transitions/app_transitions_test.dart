import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Rec extends RuledSounds {
  _Rec(DateTime Function() now) : super(now: now);
  final played = <String>[];
  var stopped = 0;
  bool on = true;
  @override
  bool get enabled => on;
  @override
  bool has(String id) => true;
  @override
  void play(String id, {required bool screen}) => played.add(id);
  @override
  void stopLastTap() => stopped++;
  @override
  void stop() {}
}

Widget _app({required bool reduce, required GlobalKey<NavigatorState> nav}) => MaterialApp(
      navigatorKey: nav,
      theme: AppTheme.light(),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduce), child: child!),
      home: const Text('A'),
    );

/// 013 T007: durações, reduzir movimento e "um som por ação".
void main() {
  testWidgets('nenhuma transição passa de 350 ms; o push/pop dura o mesmo que o som (300 ms)', (tester) async {
    for (final t in AppTransition.values) {
      expect(t.ms, lessThanOrEqualTo(350), reason: t.id);
    }
    expect(const AppPageTransitionsBuilder().transitionDuration, const Duration(milliseconds: 300));
    expect(AppTheme.light().pageTransitionsTheme.builders[TargetPlatform.android], isA<AppPageTransitionsBuilder>());
  });

  testWidgets('avançar desliza; com reduzir movimento só esmaece', (tester) async {
    for (final reduce in [false, true]) {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_app(reduce: reduce, nav: nav));
      nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Text('B')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final slides = find.ancestor(of: find.text('B'), matching: find.byType(SlideTransition));
      expect(slides, reduce ? findsNothing : findsWidgets, reason: 'reduce=$reduce');
      await tester.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('transição logo depois de um toque corta o toque; desligado não toca nada', () {
    var clock = DateTime(2026, 12, 4);
    final rec = _Rec(() => clock);
    rec.tap(SoundLocal.catalogo, TapKind.secundario);
    clock = clock.add(const Duration(milliseconds: 30));
    rec.transition();
    expect(rec.stopped, 1);
    expect(rec.played.last, 'transition');
    clock = clock.add(const Duration(seconds: 1));
    rec.transition();
    expect(rec.stopped, 1, reason: 'sem toque recente, nada a cortar');
    rec.on = false;
    rec.transition();
    expect(rec.played.where((p) => p == 'transition').length, 2);
  });
}
