import 'synth.dart';

/// Receitas dos sons (012), copiadas da mesa de sons da prévia 04
/// (`.claude/skills/visual-nao-implementado-04/index.html`, padrão do som desde a constitution 2.0.0).
/// Os sons das telas que a prévia não tem são montados só com as peças dela.
///
/// Cada `mark(nome, t)` usa o nome do marco da `AnimationTimeline` do Design System: o teste de
/// sincronia (FR-015) confere estes instantes contra os da animação.

typedef Hit = void Function(Synth s, double f, double g, double t, double d);

class Family {
  const Family(this.name, this.timbre, this.f, this.hit);
  final String name;
  final String timbre;
  final double f;
  final Hit hit;
}

/// Famílias de timbre, uma por local (FR-012).
final families = <String, Family>{
  'conta': Family('Entrada e conta', 'madeira do balcão', 420, (s, f, g, t, d) {
    s.osc(f, t, g * .9, .004, .11 * d);
    s.osc(f * 2.6, t, g * .22, .003, .05 * d);
    s.nz(t, g * .15, .003, .03 * d, type: 'bandpass', f: f * 3, q: 2);
  }),
  'catalogo': const Family('Catálogo', 'porcelana da xícara', 1180, _porcelain),
  'carrinho': const Family('Carrinho e pagamento', 'gota de café', 520, _drop),
  'entrega': Family('Entrega e mapa', 'grãos de café no saco', 1700, (s, f, g, t, d) => _beans(s, f, g, t, d)),
  'perfil': Family('Perfil', 'caneca de cerâmica fosca', 560, (s, f, g, t, d) {
    s.osc(f, t, g * .75, .006, .14 * d, type: 'triangle');
    s.osc(f * 2.1, t, g * .1, .005, .07 * d);
  }),
  // Depois da prévia (024–029): as mesmas peças. ADM = porcelana mais grave e curta (colher no pires,
  // discreta); entregador = os grãos, mais fortes e curtos, para ouvir na rua.
  'adm': Family('Painel de ADM', 'colher no pires', 980, (s, f, g, t, d) => _porcelain(s, f, g * .8, t, d * .55)),
  'entregador': Family('Entregador', 'grãos de café, mais fortes', 1500, (s, f, g, t, d) => _beans(s, f, g * 1.3, t, d * .7)),
};

void _porcelain(Synth s, double f, double g, double t, double d) {
  s.osc(f, t, g * .55, .004, .32 * d);
  s.osc(f * 1.58, t, g * .2, .004, .22 * d);
  s.osc(f * 2.43, t, g * .08, .003, .14 * d);
}

void _drop(Synth s, double f, double g, double t, double d) {
  s.osc(f * .65, t, g * .9, .004, .09 * d, f2: f * 1.55, glide: .05 * d);
  s.osc(f * 1.9, t + .012, g * .1, .004, .05 * d);
}

void _beans(Synth s, double f, double g, double t, double d) {
  for (var i = 0; i < 3; i++) {
    final dt = const [0, .022, .05][i] + s.random.nextDouble() * .008;
    s.nz(t + dt, g * (.75 - i * .2), .003, .035 * d, type: 'bandpass', f: f * (1 - i * .08), q: 5, send: .22);
  }
  s.osc(f * .3, t, g * .18, .004, .06 * d);
}

/// Volume dos toques: bem abaixo das telas de animação (prévia: `G = .14`).
const tapGain = .14;

typedef TypePlay = void Function(Synth s, void Function(double f, double g, double t, double d) h, Family m, double t);

/// Tipos de botão: a mesma variação em todas as famílias (FR-012).
final tapTypes = <String, TypePlay>{
  'primario': (s, h, m, t) {
    h(m.f, 1, t, 1);
    h(m.f * 1.26, .9, t + .075, 1.2);
  },
  'secundario': (s, h, m, t) => h(m.f * .84, .8, t, 1),
  'icone': (s, h, m, t) => h(m.f * 1.5, .6, t, .55),
  'adicionar': (s, h, m, t) {
    _drop(s, 480, .8 * tapGain, t, 1);
    h(m.f * 2, .45, t + .06, .9);
  },
  'selecao': (s, h, m, t) => h(m.f * 1.19, .45, t, .45),
  'stepper_mais': (s, h, m, t) {
    h(m.f, .45, t, .5);
    h(m.f * 1.12, .55, t + .045, .6);
  },
  'stepper_menos': (s, h, m, t) {
    h(m.f * 1.12, .45, t, .5);
    h(m.f, .55, t + .045, .6);
  },
  'aba': (s, h, m, t) {
    s.nz(t, .045, .03, .1, type: 'bandpass', f: 700, f2: 1300, q: .8, send: .3);
    h(m.f, .35, t + .03, .6);
  },
  'voltar': (s, h, m, t) {
    h(m.f * 1.26, .7, t, .8);
    h(m.f, .8, t + .075, 1.1);
  },
  'destrutivo': (s, h, m, t) => h(m.f * .6, .85, t, 1.5),
};

void tap(Synth s, String local, String type) {
  final m = families[local]!;
  tapTypes[type]!(s, (f, g, tt, d) => m.hit(s, f, g * tapGain, tt, d), m, .005);
}

// ---------------------------------------------------------------- peças das telas (prévia: SFX)

void _whoosh(Synth s, double t) => s.nz(t, .05, .08, .22, type: 'bandpass', f: 420, f2: 1300, q: .8, send: .35);

void _pour(Synth s, double t) {
  s.nz(t, .1, .35, .45, type: 'bandpass', f: 320, f2: 1100, q: 1.2, sustain: .7, send: .35);
  for (var i = 0; i < 7; i++) {
    _drop(s, 380 + s.random.nextDouble() * 420, .1, t + .15 + s.random.nextDouble() * 1.1, .9);
  }
}

void _clink(Synth s, double t) {
  _porcelain(s, 1400, .45, t, 1.6);
  _porcelain(s, 1760, .28, t + .13, 1.4);
}

void _hiss(Synth s, double t) => s.nz(t, .06, .3, .6, type: 'bandpass', f: 2600, f2: 1800, q: .6, sustain: .3, send: .4);

void _low(Synth s, double t, [double g = 1]) {
  s.osc(196, t, .16 * g, .03, .7, f2: 147, glide: .5, send: .4);
  s.osc(392, t, .035 * g, .03, .4);
}

void _thud(Synth s, double t) {
  s.osc(150, t, .28, .008, .3, f2: 60, glide: .2, send: .3);
  s.nz(t, .1, .006, .12, f: 380, send: .3);
  _porcelain(s, 1250, .22, t + .04, .8);
  _porcelain(s, 1610, .15, t + .11, .6);
}

void _fallWhistle(Synth s, double t, double dur) => s.osc(900, t, .035, .05, dur - .05, f2: 320, glide: dur, send: .35);

void _burst(Synth s, double t, [double g = 1]) {
  final d = .05 + s.random.nextDouble() * .03;
  s.osc(118, t, .06 * g, .003, d, type: 'sawtooth', send: .25);
  s.osc(236, t, .025 * g, .003, d, type: 'square', send: .2);
  s.nz(t, .05 * g, .002, .04, type: 'bandpass', f: 2400 + s.random.nextDouble() * 1200, q: 1.5, send: .3);
}

void _fizz(Synth s, double t) => s.nz(t, .03, .01, .35, type: 'bandpass', f: 1800, f2: 400, q: .8, send: .4);

void _plin(Synth s, double t, double f) {
  s.osc(f, t, .1, .004, .45, send: .45);
  s.osc(f * 2, t, .025, .004, .25, send: .45);
}

void _plinBig(Synth s, double t) {
  s.osc(1047, t, .13, .005, 1.1, send: .55);
  s.osc(2093, t, .06, .005, 1.1, send: .55);
  s.osc(1568, t + .01, .05, .005, .9, send: .55);
}

void _tick(Synth s, double t) {
  s.osc(118, t, .02, .003, .04, type: 'sawtooth', send: .2);
  s.nz(t, .018, .002, .025, type: 'highpass', f: 3000, send: .2);
}

/// Café passando pela tela (1900 ms).
void _pass(Synth s, double t) => s.nz(t, .08, .3, .6, type: 'bandpass', f: 300, f2: 1000, q: 1.1, sustain: 1, send: .35);

// ---------------------------------------------------------------- sons de tela

/// Id → (duração do arquivo em s, receita). Os nomes dos marcos são os do Design System.
final screens = <String, (double, void Function(Synth s))>{
  'coffee_steaming': (2.2, (s) {
    s.mark('appears', 0);
    _pour(s, 0);
  }),
  'coffee_spilled': (3.4, (s) {
    s.mark('fall_starts', 0);
    _fallWhistle(s, 0, 1.1);
    s.mark('cup_hits', 1.152);
    _thud(s, 1.152);
    s.mark('cup_tips', 1.44);
    _porcelain(s, 1100, .2, 1.44, .8);
    s.mark('drops_fly', 1.62);
    for (var i = 0; i < 5; i++) {
      _drop(s, 300 + s.random.nextDouble() * 300, .1, 1.62 + s.random.nextDouble() * .7, 1);
    }
    s.mark('spill_starts', 1.728);
    s.nz(1.728, .08, .12, .254, type: 'bandpass', f: 900, f2: 280, q: .9, sustain: .49, send: .4);
    s.mark('puddle_full', 2.592);
  }),
  'cup_empty': (1.4, (s) {
    s.mark('spoon_1', 0);
    _porcelain(s, 1500, .38, 0, 1.3);
    s.mark('spoon_2', .26);
    _porcelain(s, 1500, .26, .26, 1.1);
  }),
  'server_down': (3.0, (s) {
    s.mark('fall_starts', 0);
    _fallWhistle(s, 0, .95);
    s.mark('cup_hits', 1);
    _thud(s, 1);
    const flicker = [0, .11, .19, .36, .43, .62];
    for (var i = 0; i < flicker.length; i++) {
      s.mark('flicker_${i + 1}', 1.35 + flicker[i]);
      _burst(s, 1.35 + flicker[i], i == 5 ? .5 : 1);
    }
    s.mark('sign_off', 2.01);
    _fizz(s, 2.01);
  }),
  'no_internet': (2.8, (s) {
    s.mark('appears', 0);
    for (var i = 0; i < 3; i++) {
      s.mark('arc_${i + 1}_out', 1 + i * .6);
    }
    s.nz(0, .06, .05, .6, type: 'bandpass', f: 2600, f2: 900, q: .6, sustain: 1.55, send: .4, steps: [(.4, 1), (1, .6), (1.6, .3)]);
  }),
  'no_internet_return': (3.3, (s) {
    const f = [1047.0, 1319.0, 1568.0];
    for (var i = 0; i < 3; i++) {
      s.mark('arc_${i + 1}_in', i * .2);
      _plin(s, i * .2, f[i]);
    }
    s.mark('wifi_full', .9);
    _plinBig(s, .9);
    s.mark('pass_starts', 1.25);
    _pass(s, 1.25);
  }),
  'payment_success': (2.8, (s) {
    s.mark('fill_starts', 0);
    _pour(s, 0);
    s.mark('screen_full', 1.5);
    s.mark('check_starts', 1.75);
    _clink(s, 1.75);
  }),
  'payment_failure': (2.9, (s) {
    s.mark('smoke_starts', 0);
    _hiss(s, 0);
    s.mark('x_stroke_1', 1.75);
    _low(s, 1.75);
    s.mark('x_stroke_2', 1.95);
    _low(s, 1.95, .5);
  }),
  'payment_exit_success': (1.0, (s) {
    s.mark('exit_starts', 0);
    s.nz(0, .07, .15, .3, type: 'bandpass', f: 500, f2: 1400, q: 1, sustain: .35, send: .35);
    s.mark('destination', .8);
  }),
  'payment_exit_failure': (1.0, (s) {
    s.mark('exit_starts', 0);
    s.nz(0, .05, .15, .3, type: 'bandpass', f: 2600, f2: 1500, q: .6, sustain: .35, send: .4);
    s.mark('destination', .8);
  }),
  'coffee_pass': (2.1, (s) {
    s.mark('pass_starts', 0);
    _pass(s, 0);
    s.mark('revealed', 1.9);
  }),
  'server_down_recover': (3.3, (s) {
    s.mark('cup_rises', 0);
    s.osc(320, 0, .03, .05, .65, f2: 900, glide: .7, send: .35);
    s.mark('cup_back', .7);
    _porcelain(s, 1300, .22, .7, .7);
    for (var i = 0; i < 3; i++) {
      s.mark('flicker_${i + 1}', const [.75, .85, .92][i]);
      _tick(s, const [.75, .85, .92][i]);
    }
    s.mark('sign_on', 1);
    s.osc(118, 1, .035, .08, .7, send: .3);
    _plin(s, 1, 1568);
    s.mark('pass_starts', 1.3);
    _pass(s, 1.3);
  }),
  'server_down_retry_fail': (1.5, (s) {
    s.mark('try_1', .3);
    _tick(s, .3);
    s.mark('try_2', .4);
    _tick(s, .4);
    for (var i = 0; i < 3; i++) {
      s.mark('zap_${i + 1}', const [.6, .7, .76][i]);
      _burst(s, const [.6, .7, .76][i]);
    }
    s.mark('sign_off', .9);
    _fizz(s, .9);
  }),
  'coffee_spilled_recover': (3.1, (s) {
    s.mark('coffee_back', 0);
    s.nz(0, .07, .05, .2, type: 'bandpass', f: 280, f2: 900, q: .9, sustain: .25, send: .4);
    s.mark('puddle_gone', .5);
    s.osc(300, .3, .03, .05, .65, f2: 700, glide: .7, send: .35);
    s.mark('cup_upright', 1);
    _clink(s, 1);
    s.mark('pass_starts', 1);
    _pass(s, 1);
  }),
  'coffee_spilled_retry_fail': (2.2, (s) {
    s.osc(300, 0, .03, .05, .5, f2: 700, glide: .56, send: .35);
    s.mark('cup_upright', .56);
    _porcelain(s, 1300, .18, .56, .6);
    s.mark('wobble_1', .8);
    _porcelain(s, 1250, .14, .8, .5);
    s.mark('wobble_2', .992);
    _porcelain(s, 1450, .14, .992, .5);
    s.mark('tips_spills', 1.2);
    _porcelain(s, 1100, .2, 1.2, .8);
    s.nz(1.2, .07, .08, .2, type: 'bandpass', f: 900, f2: 300, q: .9, sustain: .12, send: .4);
    s.mark('falls_again', 1.6);
    _thud(s, 1.6);
  }),
  'cup_empty_recover': (3.0, (s) {
    s.mark('fill_starts', 0);
    s.nz(0, .09, .2, .25, type: 'bandpass', f: 320, f2: 1100, q: 1.2, sustain: .45, send: .35);
    s.mark('cup_full', .9);
    _porcelain(s, 1500, .25, .9, 1);
    s.mark('pass_starts', .9);
    _pass(s, .9);
  }),
  // ---- Depois da prévia, montados com as peças dela ----
  'order_cancelled': (2.4, (s) {
    s.mark('appears', 0);
    s.osc(620, 0, .03, .05, .5, f2: 520, glide: .5, send: .35); // porcelana rangendo baixinho
    s.mark('tips', .6);
    _porcelain(s, 1100, .18, .6, .8);
    s.mark('spill_starts', .9);
    s.nz(.9, .06, .15, .3, type: 'bandpass', f: 800, f2: 260, q: .9, sustain: .45, send: .4); // líquido lento
    s.mark('puddle_full', 1.8);
    _low(s, 1.8, .6); // nota descendente suave, sem soar como erro
  }),
  'account_review': (2.4, (s) {
    s.mark('appears', 0);
    s.mark('key_touches', .4);
    _porcelain(s, 1250, .2, .4, .8);
    s.mark('turn_1', 1);
    _porcelain(s, 1400, .14, 1, .6);
    s.mark('turn_2', 1.6);
    _porcelain(s, 1400, .14, 1.6, .6);
    s.mark('key_in', 1.8);
    _porcelain(s, 1100, .16, 1.8, .9);
  }),
  'account_review_retry': (1.1, (s) {
    s.mark('turn_starts', 0);
    _porcelain(s, 1400, .14, 0, .6);
    s.mark('turn_ends', .6);
    _porcelain(s, 1100, .14, .6, .8);
  }),
  'account_blocked': (2.2, (s) {
    s.mark('appears', 0);
    _porcelain(s, 1180, .12, 0, .6);
    s.mark('sad_face', .3);
    _low(s, .3, .4);
    s.mark('bars_start', .5);
    s.osc(700, .5, .02, .05, .7, type: 'triangle', f2: 380, glide: .8, send: .35); // metal descendo
    s.mark('bars_down', 1.3);
    s.mark('slam', 1.4);
    _thud(s, 1.4);
  }),
  'delivery_at_door': (2.2, (s) {
    s.mark('pass_starts', 0);
    _pass(s, 0);
    s.osc(90, 0, .03, .2, 1.4, type: 'sawtooth', f2: 110, glide: 1.4, send: .2); // ronco baixo da moto
    for (final (name, t) in const [('horn_1', .75), ('horn_2', .95)]) {
      s.mark(name, t);
      _plin(s, t, 880); // buzininha "bi-bi", macia
    }
    s.mark('revealed', 1.9);
  }),
  'search_bar_rise': (0.8, (s) {
    s.mark('lift', 0);
    s.nz(0, .04, .05, .25, type: 'bandpass', f: 900, f2: 1600, q: .9, send: .3); // deslize de porcelana
    s.mark('arrive', .38);
    _porcelain(s, 1500, .1, .38, .5);
  }),
  'notification_in': (0.9, (s) {
    s.mark('note_1', 0);
    _porcelain(s, 1400, .16, 0, .7);
    s.mark('note_2', .12);
    _porcelain(s, 1760, .12, .12, .7);
  }),
  // 013: transição de tela ("whoosh" da prévia), 300 ms.
  'transition': (0.6, (s) {
    s.mark('starts', 0);
    _whoosh(s, 0);
    s.mark('ends', .3);
  }),
};
