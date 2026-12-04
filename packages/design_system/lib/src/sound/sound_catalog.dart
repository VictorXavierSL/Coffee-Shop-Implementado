import '../animations/animation_timeline.dart';
import '../animations/state_animation_id.dart';

/// Um som de tela e a animação que ele acompanha (012 FR-014).
class SoundCue {
  const SoundCue(this.id, this.timeline, this.soundMarks);

  /// Id do arquivo (`assets/sounds/<id>.wav`); o mesmo id da animação.
  final String id;
  final AnimationTimeline? timeline;

  /// Marcos da linha do tempo que têm som (os que o teste de sincronia confere).
  final List<String> soundMarks;
}

/// Catálogo dos sons de tela (contrato `specs/012-sons-interface/contracts/sound-catalog.md`).
abstract final class SoundCatalog {
  static const package = 'design_system';

  /// Caminho do arquivo dentro do pacote (para o app tocar).
  static String asset(String id) => 'packages/$package/assets/sounds/$id.wav';

  static final cues = <SoundCue>[
    for (final a in StateAnimationId.values) SoundCue(a.key, a.timeline, _marks[a.key] ?? const []),
    const SoundCue('payment_exit_success', paymentExitTimeline, ['exit_starts', 'destination']),
    const SoundCue('payment_exit_failure', paymentExitTimeline, ['exit_starts', 'destination']),
    const SoundCue('notification_in', null, ['note_1', 'note_2']),
    const SoundCue('transition', null, ['starts', 'ends']),
  ];

  static SoundCue? of(String id) => cues.where((c) => c.id == id).firstOrNull;

  static const _marks = <String, List<String>>{
    'coffee_steaming': ['appears'],
    'coffee_spilled': ['fall_starts', 'cup_hits', 'cup_tips', 'drops_fly', 'spill_starts', 'puddle_full'],
    'coffee_spilled_recover': ['coffee_back', 'puddle_gone', 'cup_upright', 'pass_starts'],
    'coffee_spilled_retry_fail': ['cup_upright', 'wobble_1', 'wobble_2', 'tips_spills', 'falls_again'],
    'cup_empty': ['spoon_1', 'spoon_2'],
    'cup_empty_recover': ['fill_starts', 'cup_full', 'pass_starts'],
    'server_down': ['fall_starts', 'cup_hits', 'flicker_1', 'flicker_2', 'flicker_3', 'flicker_4', 'flicker_5', 'flicker_6', 'sign_off'],
    'server_down_recover': ['cup_rises', 'cup_back', 'flicker_1', 'flicker_2', 'flicker_3', 'sign_on', 'pass_starts'],
    'server_down_retry_fail': ['try_1', 'try_2', 'zap_1', 'zap_2', 'zap_3', 'sign_off'],
    'no_internet': ['appears', 'arc_1_out', 'arc_2_out', 'arc_3_out'],
    'no_internet_return': ['arc_1_in', 'arc_2_in', 'arc_3_in', 'wifi_full', 'pass_starts'],
    'payment_success': ['fill_starts', 'screen_full', 'check_starts'],
    'payment_failure': ['smoke_starts', 'x_stroke_1', 'x_stroke_2'],
    'coffee_pass': ['pass_starts', 'revealed'],
    'delivery_at_door': ['pass_starts', 'horn_1', 'horn_2', 'revealed'],
    'order_cancelled': ['appears', 'tips', 'spill_starts', 'puddle_full'],
    'account_review': ['appears', 'key_touches', 'turn_1', 'turn_2', 'key_in'],
    'account_review_retry': ['turn_starts', 'turn_ends'],
    'account_blocked': ['appears', 'sad_face', 'bars_start', 'bars_down', 'slam'],
    'search_bar_rise': ['lift', 'arrive'],
  };
}
