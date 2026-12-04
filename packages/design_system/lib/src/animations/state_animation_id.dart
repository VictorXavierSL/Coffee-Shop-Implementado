import 'animation_timeline.dart';

/// Identificadores das animações de estado (spec 003 data-model; tempos da 012 FR-014).
///
/// As telas e componentes pedem a animação **pelo id**; trocar o desenho de um id é trocar o
/// que está registrado no [StateAnimationRegistry], sem mexer em nenhuma cena.
enum StateAnimationId {
  coffeeSteaming('coffee_steaming', AnimationTimeline(
    durationMs: 2800,
    loops: true,
    marks: [TimelineMark('appears', 0), TimelineMark('loop_end', 2800)],
  )),
  coffeeSpilled('coffee_spilled', AnimationTimeline(durationMs: 2592, marks: [
    TimelineMark('fall_starts', 0),
    TimelineMark('cup_hits', 1152),
    TimelineMark('cup_tips', 1440),
    TimelineMark('drops_fly', 1620),
    TimelineMark('spill_starts', 1728),
    TimelineMark('puddle_full', 2592),
  ])),
  coffeeSpilledRecover('coffee_spilled_recover', AnimationTimeline(durationMs: 2900, marks: [
    TimelineMark('coffee_back', 0),
    TimelineMark('puddle_gone', 500),
    TimelineMark('cup_upright', 1000),
    TimelineMark('pass_starts', 1000),
    TimelineMark('revealed', 2900),
  ])),
  coffeeSpilledRetryFail('coffee_spilled_retry_fail', AnimationTimeline(durationMs: 1600, marks: [
    TimelineMark('rising', 0),
    TimelineMark('cup_upright', 560),
    TimelineMark('wobble_1', 800),
    TimelineMark('wobble_2', 992),
    TimelineMark('tips_spills', 1200),
    TimelineMark('falls_again', 1600),
  ])),
  cupEmpty('cup_empty', AnimationTimeline(durationMs: 260, isStatic: true, marks: [
    TimelineMark('spoon_1', 0),
    TimelineMark('spoon_2', 260),
  ])),
  cupEmptyRecover('cup_empty_recover', AnimationTimeline(durationMs: 2800, marks: [
    TimelineMark('fill_starts', 0),
    TimelineMark('cup_full', 900),
    TimelineMark('pass_starts', 900),
    TimelineMark('revealed', 2800),
  ])),
  serverDown('server_down', AnimationTimeline(durationMs: 2400, marks: [
    TimelineMark('fall_starts', 0),
    TimelineMark('cup_hits', 1000),
    TimelineMark('flicker_1', 1350),
    TimelineMark('flicker_2', 1460),
    TimelineMark('flicker_3', 1540),
    TimelineMark('flicker_4', 1710),
    TimelineMark('flicker_5', 1780),
    TimelineMark('flicker_6', 1970),
    TimelineMark('sign_off', 2010),
    TimelineMark('fizz_end', 2400),
  ])),
  serverDownRecover('server_down_recover', AnimationTimeline(durationMs: 3200, marks: [
    TimelineMark('cup_rises', 0),
    TimelineMark('cup_back', 700),
    TimelineMark('flicker_1', 750),
    TimelineMark('flicker_2', 850),
    TimelineMark('flicker_3', 920),
    TimelineMark('sign_on', 1000),
    TimelineMark('pass_starts', 1300),
    TimelineMark('revealed', 3200),
  ])),
  serverDownRetryFail('server_down_retry_fail', AnimationTimeline(durationMs: 900, marks: [
    TimelineMark('try_1', 300),
    TimelineMark('try_2', 400),
    TimelineMark('zap_1', 600),
    TimelineMark('zap_2', 700),
    TimelineMark('zap_3', 760),
    TimelineMark('sign_off', 900),
  ])),
  noInternet('no_internet', AnimationTimeline(durationMs: 2200, marks: [
    TimelineMark('appears', 0),
    TimelineMark('arc_1_out', 1000),
    TimelineMark('arc_2_out', 1600),
    TimelineMark('arc_3_out', 2200),
  ])),
  noInternetReturn('no_internet_return', AnimationTimeline(durationMs: 3150, marks: [
    TimelineMark('arc_1_in', 0),
    TimelineMark('arc_2_in', 200),
    TimelineMark('arc_3_in', 400),
    TimelineMark('wifi_full', 900),
    TimelineMark('pass_starts', 1250),
    TimelineMark('revealed', 3150),
  ])),
  paymentSuccess('payment_success', AnimationTimeline(durationMs: 2300, marks: [
    TimelineMark('fill_starts', 0),
    TimelineMark('screen_full', 1500),
    TimelineMark('check_starts', 1750),
    TimelineMark('check_done', 2300),
  ])),
  paymentFailure('payment_failure', AnimationTimeline(durationMs: 2300, marks: [
    TimelineMark('smoke_starts', 0),
    TimelineMark('screen_full', 1500),
    TimelineMark('x_stroke_1', 1750),
    TimelineMark('x_stroke_2', 1950),
    TimelineMark('x_done', 2300),
  ])),
  coffeePass('coffee_pass', AnimationTimeline(durationMs: 1900, marks: [
    TimelineMark('pass_starts', 0),
    TimelineMark('covered', 950),
    TimelineMark('revealed', 1900),
    ])),
  /// "Seu café está na porta!" (016 R7): o café passa com a motinha; buzina em 750 e 950 ms.
  deliveryAtDoor('delivery_at_door', AnimationTimeline(durationMs: 1900, marks: [
    TimelineMark('pass_starts', 0),
    TimelineMark('horn_1', 750),
    TimelineMark('horn_2', 950),
    TimelineMark('revealed', 1900),
  ])),
  /// "Pedido cancelado com sucesso." (017 R7): xícara triste tomba e derrama.
  orderCancelled('order_cancelled', AnimationTimeline(durationMs: 2000, marks: [
    TimelineMark('appears', 0),
    TimelineMark('tips', 600),
    TimelineMark('spill_starts', 900),
    TimelineMark('puddle_full', 1800),
    TimelineMark('message', 2000),
  ])),
  /// Perfil em análise (030 R4): o café de rosto neutro, a chave encosta, dá duas voltas e fica
  /// dentro da xícara. Uma vez, parada no quadro final.
  accountReview('account_review', AnimationTimeline(durationMs: 1800, marks: [
    TimelineMark('appears', 0),
    TimelineMark('key_touches', 400),
    TimelineMark('turn_1', 1000),
    TimelineMark('turn_2', 1600),
    TimelineMark('key_in', 1800),
  ])),
  /// "Tentar de novo" sem sucesso na análise (030 R4): só mais uma volta da chave.
  accountReviewRetry('account_review_retry', AnimationTimeline(durationMs: 600, marks: [
    TimelineMark('turn_starts', 0),
    TimelineMark('turn_ends', 600),
  ])),
  /// Perfil bloqueado (030 R4): o café fica triste e as grades descem na frente, com a batida.
  accountBlocked('account_blocked', AnimationTimeline(durationMs: 1400, marks: [
    TimelineMark('appears', 0),
    TimelineMark('sad_face', 300),
    TimelineMark('bars_start', 500),
    TimelineMark('bars_down', 1300),
    TimelineMark('slam', 1400),
  ])),
  /// Barra de busca que sobe ao topo (031 research R7). Não é tela de estado: só a linha do
  /// tempo mora aqui; a transição fica no app (`lib/app/transitions/search_bar_rise_route.dart`).
  searchBarRise('search_bar_rise', AnimationTimeline(durationMs: 380, marks: [
    TimelineMark('lift', 0),
    TimelineMark('arrive', 380),
    TimelineMark('keyboard', 380),
  ]));

  const StateAnimationId(this.key, this.timeline);

  /// Identificador estável (o mesmo da 012 e do `docs/ASSETS.md`).
  final String key;
  final AnimationTimeline timeline;

  /// `true` nas linhas do tempo de navegação (sem desenho no registro nem tela de estado).
  bool get isNavigation => this == searchBarRise;
}

/// Saída do resultado do pagamento (012 FR-014: "0 começa a passar · 800 destino aparece").
const paymentExitTimeline = AnimationTimeline(durationMs: 800, marks: [
  TimelineMark('exit_starts', 0),
  TimelineMark('destination', 800),
]);
