import 'package:flutter/widgets.dart';

import '../sound/app_sounds.dart';
import 'state_animation_id.dart';
import 'state_animation_registry.dart';

/// Toca a animação [id] uma vez e para no quadro final (laço só em `coffee_steaming`).
///
/// - Com "reduzir movimento" do sistema (`MediaQuery.disableAnimationsOf`), mostra direto o
///   quadro final (FR-006).
/// - [onMark] é chamado em cada marco da linha do tempo (o som da onda 8 se liga aqui).
/// - Mudar [playToken] reinicia a animação (botão "Repetir" do Sample App).
class StateAnimationView extends StatefulWidget {
  const StateAnimationView({
    super.key,
    required this.id,
    this.dimension,
    this.onMark,
    this.onCompleted,
    this.registry,
    this.playToken = 0,
  });

  final StateAnimationId id;

  /// Lado do quadrado; `null` = ocupa o espaço disponível (tela inteira).
  final double? dimension;
  final ValueChanged<String>? onMark;
  final VoidCallback? onCompleted;
  final StateAnimationRegistry? registry;
  final int playToken;

  @override
  State<StateAnimationView> createState() => _StateAnimationViewState();
}

class _StateAnimationViewState extends State<StateAnimationView> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addListener(_emitMarks)
    ..addStatusListener(_onStatus);
  double _lastMs = -1;
  bool _started = false;

  int get _durationMs => widget.id.timeline.durationMs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _play();
    }
  }

  @override
  void didUpdateWidget(StateAnimationView old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.playToken != widget.playToken) _play();
  }

  void _play() {
    final timeline = widget.id.timeline;
    _controller.duration = timeline.duration;
    _lastMs = -1;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (timeline.isStatic || reduce) {
      // 012: ilustração parada toca o som inteiro; "reduzir movimento" toca só o fim, curto.
      if (timeline.isStatic) {
        AppSounds.instance.cue(widget.id.key);
      } else {
        AppSounds.instance.cueFinal(widget.id.key);
      }
      _controller.value = 1;
      _emitAllMarks();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onCompleted?.call();
      });
      return;
    }
    // 012 FR-014: o som começa no mesmo frame da animação (no laço do loading, só no início).
    AppSounds.instance.cue(widget.id.key);
    if (timeline.loops) {
      _controller.repeat();
    } else {
      _controller.forward(from: 0);
    }
  }

  void _emitAllMarks() {
    for (final m in widget.id.timeline.marks) {
      widget.onMark?.call(m.name);
    }
  }

  void _emitMarks() {
    final onMark = widget.onMark;
    if (onMark == null) return;
    final now = _controller.value * _durationMs;
    if (now < _lastMs) _lastMs = -1; // laço recomeçou
    for (final m in widget.id.timeline.marks) {
      if (m.ms > _lastMs && m.ms <= now) onMark(m.name);
    }
    _lastMs = now;
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !widget.id.timeline.loops) {
      widget.onCompleted?.call();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final registry = widget.registry ?? StateAnimationRegistry.instance;
    final builder = registry.resolve(widget.id);
    final child = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => builder(context, _controller.value * _durationMs),
    );
    final d = widget.dimension;
    return Semantics(
      image: true,
      label: 'Animação ${widget.id.key}',
      child: d == null ? SizedBox.expand(child: child) : SizedBox.square(dimension: d, child: child),
    );
  }
}
