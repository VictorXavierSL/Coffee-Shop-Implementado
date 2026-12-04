/// Local do app: escolhe a família de timbre dos toques (012 FR-012).
enum SoundLocal { conta, catalogo, carrinho, entrega, perfil, adm, entregador }

/// Tipo de botão: escolhe a variação dentro da família (012 FR-012).
enum TapKind {
  primario('primario'),
  secundario('secundario'),
  icone('icone'),
  adicionar('adicionar'),
  selecao('selecao'),
  stepperMais('stepper_mais'),
  stepperMenos('stepper_menos'),
  aba('aba'),
  voltar('voltar'),
  destrutivo('destrutivo');

  const TapKind(this.id);
  final String id;
}

/// Porta dos sons do app (012). O Design System só fala com esta interface; o app liga a
/// implementação com o pacote de áudio (constitution 2.3.0). Padrão: [NoSounds].
abstract class AppSounds {
  /// Implementação em uso (o Composition Root do app troca).
  static AppSounds instance = const NoSounds();

  /// Último local tocado: folhas e diálogos abertos por um toque herdam a família de quem abriu.
  static SoundLocal lastLocal = SoundLocal.catalogo;

  static String tapId(SoundLocal local, TapKind kind) => 'tap_${local.name}_${kind.id}';

  void tap(SoundLocal local, TapKind kind);

  /// Som de uma tela de animação, no mesmo frame em que ela começa (FR-014).
  void cue(String id);

  /// "Reduzir movimento": só o fim do som, curto (edge case da 012).
  void cueFinal(String id);

  /// 013: som de troca de tela. Um som por ação: se um toque tocou agora há pouco, ele é cortado.
  void transition();

  void stop();
}

class NoSounds implements AppSounds {
  const NoSounds();
  @override
  void tap(SoundLocal local, TapKind kind) {}
  @override
  void cue(String id) {}
  @override
  void cueFinal(String id) {}
  @override
  void transition() {}
  @override
  void stop() {}
}

/// Regras comuns às implementações (FR-009, FR-012, US2): no máximo um toque a cada 45 ms,
/// arquivo ausente → mesmo tipo em `catalogo` → silêncio, preferência desligada → nada.
abstract class RuledSounds implements AppSounds {
  RuledSounds({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  DateTime? _lastTap;

  static const tapGap = Duration(milliseconds: 45);

  /// "Sons do app" ligado e o app em primeiro plano.
  bool get enabled;

  /// O arquivo do som existe.
  bool has(String id);

  /// Toca o arquivo (toque: volume já é o do arquivo, ~30% das telas).
  void play(String id, {required bool screen});

  /// Instante do último toque (a 013 usa para tocar só o som de transição).
  DateTime? get lastTapAt => _lastTap;

  @override
  void tap(SoundLocal local, TapKind kind) {
    AppSounds.lastLocal = local;
    if (!enabled) return;
    final now = _now();
    if (_lastTap != null && now.difference(_lastTap!) < tapGap) return;
    final id = [AppSounds.tapId(local, kind), AppSounds.tapId(SoundLocal.catalogo, kind)].where(has).firstOrNull;
    if (id == null) return;
    _lastTap = now;
    play(id, screen: false);
  }

  @override
  void cue(String id) {
    if (enabled && has(id)) play(id, screen: true);
  }

  @override
  void cueFinal(String id) => cue(id);

  /// Janela do "um som por ação" (013 R4).
  static const replaceWindow = Duration(milliseconds: 120);

  /// Corta o último toque (a implementação sabe parar o som que começou).
  void stopLastTap() {}

  @override
  void transition() {
    if (!enabled || !has('transition')) return;
    if (_lastTap != null && _now().difference(_lastTap!) < replaceWindow) stopLastTap();
    play('transition', screen: false);
  }
}
