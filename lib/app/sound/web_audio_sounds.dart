import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';

import 'sound_preference.dart';

// Web Audio do navegador, sem pacote (só `dart:js_interop`).

@JS('AudioContext')
external JSFunction? get _audioContextClass;

@JS('AudioContext')
extension type _AudioContext._(JSObject _) implements JSObject {
  external _AudioContext();
  external String get state;
  external JSPromise<JSAny?> resume();
  external _Node get destination;
  external _Source createBufferSource();
  external _Buffer createBuffer(int channels, int length, int rate);
  external JSPromise<_Buffer> decodeAudioData(JSArrayBuffer data);
}

extension type _Node._(JSObject _) implements JSObject {
  external JSObject connect(_Node to);
}

extension type _Source._(JSObject _) implements _Node {
  external set buffer(_Buffer value);
  external void start([double when, double offset]);
  external void stop();
}

extension type _Buffer._(JSObject _) implements JSObject {}

@JS('window.addEventListener')
external void _onWindow(String type, JSFunction listener, bool capture);

@JS('document.addEventListener')
external void _onDocument(String type, JSFunction listener);

@JS('document.visibilityState')
external String get _visibility;

/// Sons do app na **web** (012 FR-009, ajuste de 2026-12-04): o navegador do celular (iPhone,
/// Safari ou Chrome) só toca som que começa dentro de um toque, e o `audioplayers` da web começa em
/// etapas assíncronas, então tudo era bloqueado. Aqui o `AudioContext` é liberado no primeiro toque
/// da página (um som vazio, no próprio evento) e, a partir daí, toques e sons de tela tocam a
/// qualquer momento. Os arquivos são os mesmos (`SoundCatalog.asset`), decodificados uma vez.
///
/// No iPhone, o Web Audio respeita a chave do silencioso (como pede a FR-008).
class WebAudioSounds extends RuledSounds {
  WebAudioSounds({required this.preference});

  final SoundPreference preference;
  final _buffers = <String, _Buffer>{};
  final _durations = <String, int>{};
  _AudioContext? _ctx;
  _Source? _screen;
  _Source? _lastTap;
  bool _visible = true;

  /// Arquivos ainda não decodificados, na ordem em que serão carregados.
  final _pending = <String>[];
  bool _loading = false;

  static const _manifest = 'packages/${SoundCatalog.package}/assets/sounds/manifest.json';

  @override
  bool get enabled => preference.value && _visible && _ctx != null;

  @override
  bool has(String id) {
    if (_buffers.containsKey(id)) return true;
    _prioritize(id);
    return false;
  }

  Future<void> init() async {
    try {
      if (_audioContextClass == null) return; // navegador sem Web Audio: fica mudo
      final ctx = _AudioContext();
      _ctx = ctx;
      // Liberação no primeiro gesto (captura: roda antes do Flutter tratar o toque).
      final unlock = ((JSAny? _) => _unlock()).toJS;
      for (final type in const ['touchend', 'pointerdown', 'pointerup', 'click', 'keydown']) {
        _onWindow(type, unlock, true);
      }
      _onDocument(
          'visibilitychange',
          ((JSAny? _) {
            _visible = _visibility == 'visible';
            if (!_visible) stop();
          }).toJS);
      final json = jsonDecode(await rootBundle.loadString(_manifest)) as Map<String, dynamic>;
      final sounds = json['sounds'] as Map<String, dynamic>;
      for (final e in sounds.entries) {
        _durations[e.key] = (e.value as Map)['durationMs'] as int;
      }
      // Nada é decodificado na abertura (desempenho em aparelhos intermediários): a carga começa no
      // primeiro toque, só com "Sons do app" ligado, um arquivo por vez.
      _pending
        ..addAll(sounds.keys)
        ..sort((a, b) => (a.startsWith('tap_') ? 0 : 1).compareTo(b.startsWith('tap_') ? 0 : 1));
      preference.addListener(_load);
    } catch (_) {
      _ctx = null; // FR-009: sem som, sem erro
    }
  }

  /// Decodifica em segundo plano, **um arquivo por vez com uma pausa entre eles**, para não roubar
  /// quadros das animações. Para quando "Sons do app" é desligado e continua quando volta.
  Future<void> _load() async {
    if (_loading || _ctx == null || _ctx!.state != 'running') return;
    _loading = true;
    try {
      while (_pending.isNotEmpty && preference.value) {
        final id = _pending.removeAt(0);
        try {
          final data = await rootBundle.load(SoundCatalog.asset(id));
          final bytes = Uint8List.fromList(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
          _buffers[id] = await _ctx!.decodeAudioData(bytes.buffer.toJS).toDart;
        } catch (_) {
          // Arquivo com problema: esse id fica mudo (cai em `catalogo` e depois no silêncio).
        }
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    } finally {
      _loading = false;
    }
  }

  /// Um som pedido antes de estar pronto passa para o começo da fila (fica pronto na próxima vez).
  void _prioritize(String id) {
    if (_pending.remove(id)) _pending.insert(0, id);
  }

  void _unlock() {
    final ctx = _ctx;
    if (ctx == null || ctx.state == 'running') return;
    try {
      ctx.resume();
      final src = ctx.createBufferSource()
        ..buffer = ctx.createBuffer(1, 1, 22050)
        ..connect(ctx.destination);
      src.start(0);
      ctx.resume().toDart.then((_) => _load(), onError: (Object _) {});
    } catch (_) {}
  }

  _Source? _start(String id, {double offsetSeconds = 0}) {
    final ctx = _ctx, buffer = _buffers[id];
    if (ctx == null || buffer == null) return null;
    try {
      final src = ctx.createBufferSource()
        ..buffer = buffer
        ..connect(ctx.destination);
      src.start(0, offsetSeconds);
      return src;
    } catch (_) {
      return null;
    }
  }

  @override
  void play(String id, {required bool screen}) {
    if (screen) {
      _stopScreen();
      _screen = _start(id);
    } else {
      _lastTap = _start(id) ?? _lastTap;
    }
  }

  /// "Reduzir movimento": só os últimos 700 ms do som.
  @override
  void cueFinal(String id) {
    if (!enabled || !has(id)) return;
    final ms = _durations[id] ?? 0;
    _stopScreen();
    _screen = _start(id, offsetSeconds: ms > 700 ? (ms - 700) / 1000 : 0);
  }

  /// 013: um som por ação — a transição corta o toque que acabou de começar.
  @override
  void stopLastTap() {
    try {
      _lastTap?.stop();
    } catch (_) {}
    _lastTap = null;
  }

  void _stopScreen() {
    try {
      _screen?.stop();
    } catch (_) {}
    _screen = null;
  }

  @override
  void stop() => _stopScreen();
}

/// Na web, os sons usam o Web Audio.
Future<AppSounds> createAppSounds(SoundPreference preference) async {
  final sounds = WebAudioSounds(preference: preference);
  await sounds.init();
  return sounds;
}
