import 'package:coffee_shop/app/sound/sound_preference.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Sounds extends RuledSounds {
  _Sounds(this.preference);
  final SoundPreference preference;
  final played = <String>[];
  @override
  bool get enabled => preference.value;
  @override
  bool has(String id) => true;
  @override
  void play(String id, {required bool screen}) => played.add(id);
  @override
  void stop() {}
}

/// 012 T014: "Sons do app" desligado → nada toca; o perfil mostra e inverte a preferência.
void main() {
  test('preferência ligada por padrão; desligada, nem toque nem tela tocam', () async {
    final pref = SoundPreference(persist: false);
    await pref.load();
    final sounds = _Sounds(pref);
    expect(pref.value, isTrue);
    sounds.tap(SoundLocal.carrinho, TapKind.primario);
    sounds.cue('payment_success');
    expect(sounds.played, ['tap_carrinho_primario', 'payment_success']);
    await pref.set(false);
    sounds.tap(SoundLocal.carrinho, TapKind.secundario);
    sounds.cue('server_down');
    expect(sounds.played.length, 2);
  });
}
