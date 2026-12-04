import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

class _Recorder extends RuledSounds {
  _Recorder({super.now});
  final played = <String>[];
  final cues = <String>[];
  bool on = true;
  @override
  bool get enabled => on;
  @override
  bool has(String id) => !id.startsWith('tap_entregador'); // simula um arquivo faltando
  @override
  void play(String id, {required bool screen}) => (screen ? cues : played).add(id);
  @override
  void stop() {}
}

/// 012 T009: os componentes tocam o tipo certo na família do local; desativado não toca; a tela
/// de animação pede o som no mesmo frame em que começa.
void main() {
  late _Recorder rec;
  var clock = DateTime(2026, 12, 4);
  setUp(() {
    clock = DateTime(2026, 12, 4);
    rec = _Recorder(now: () => clock);
    AppSounds.instance = rec;
  });
  tearDown(() => AppSounds.instance = const NoSounds());

  testWidgets('primário no carrinho, voltar no perfil, "+" e stepper; desativado em silêncio', (tester) async {
    await tester.pumpWidget(themed(Column(children: [
      SoundZone(
        local: SoundLocal.carrinho,
        child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: 'Fazer pedido', onPressed: () {})),
      ),
      SoundZone(
        local: SoundLocal.perfil,
        child: ActionButtonComponent(viewModel: ActionButtonFactory.back(onPressed: () {})),
      ),
      ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: 'Desativado', isEnabled: false, onPressed: () {})),
    ])));
    await tester.tap(find.text('Fazer pedido'));
    clock = clock.add(const Duration(milliseconds: 100));
    await tester.tap(find.bySemanticsLabel('Voltar'));
    clock = clock.add(const Duration(milliseconds: 100));
    await tester.tap(find.text('Desativado'));
    expect(rec.played, ['tap_carrinho_primario', 'tap_perfil_voltar']);
  });

  testWidgets('toques rápidos não se acumulam; arquivo faltando cai em catalogo; desligado não toca', (tester) async {
    var taps = 0;
    await tester.pumpWidget(themed(SoundZone(
      local: SoundLocal.entregador,
      child: ActionButtonComponent(viewModel: ActionButtonFactory.primary(label: 'Cheguei', onPressed: () => taps++)),
    )));
    await tester.tap(find.text('Cheguei'));
    await tester.tap(find.text('Cheguei')); // mesmo instante
    expect(taps, 2);
    expect(rec.played, ['tap_catalogo_primario']);
    rec.on = false;
    clock = clock.add(const Duration(seconds: 1));
    await tester.tap(find.text('Cheguei'));
    expect(rec.played.length, 1);
  });

  testWidgets('tela de animação pede o som no mesmo frame em que começa', (tester) async {
    await tester.pumpWidget(themed(const StateAnimationView(id: StateAnimationId.serverDown, dimension: 120)));
    expect(rec.cues, ['server_down'], reason: 'pedido na montagem, junto com o forward');
    await tester.pumpAndSettle();
    expect(rec.cues, ['server_down'], reason: 'uma vez só');
  });
}
