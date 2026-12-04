import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'sound_preference.dart';

/// Sons do app com o `audioplayers` (012 D-2, constitution 2.3.0). Só aqui o pacote é usado: o
/// Design System fala com a porta [AppSounds].
///
/// - Toques: um `AudioPool` por arquivo, criado na primeira vez.
/// - Telas: um player só; o som novo para o anterior (edge case "duas telas seguidas").
/// - Silencioso e outras músicas (FR-008): o `AudioContext` respeita o silencioso do iPhone e
///   não toma o foco de áudio (outra música continua).
/// - Segundo plano: para tudo. Arquivo com problema: silêncio, sem erro (FR-009).
class AudioplayersSounds extends RuledSounds with WidgetsBindingObserver {
  AudioplayersSounds({required this.preference});

  final SoundPreference preference;
  final _pools = <String, Future<AudioPool>>{};
  final _durations = <String, int>{};
  AudioPlayer? _screen;
  Future<void> Function()? _lastStop;
  bool _foreground = true;

  static const _manifest = 'packages/${SoundCatalog.package}/assets/sounds/manifest.json';

  @override
  bool get enabled => preference.value && _foreground;

  @override
  bool has(String id) => _durations.containsKey(id);

  /// Lê o manifest e prepara o áudio. Falhou → fica mudo (FR-009).
  Future<void> init() async {
    try {
      final json = jsonDecode(await rootBundle.loadString(_manifest)) as Map<String, dynamic>;
      for (final e in (json['sounds'] as Map<String, dynamic>).entries) {
        _durations[e.key] = (e.value as Map)['durationMs'] as int;
      }
      AudioCache.instance = AudioCache(prefix: '');
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        respectSilence: true,
        stayAwake: false,
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build());
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {
      _durations.clear();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) stop();
  }

  @override
  void play(String id, {required bool screen}) {
    final source = AssetSource(SoundCatalog.asset(id));
    if (screen) {
      _playScreen(source, Duration.zero);
      return;
    }
    final pool = _pools.putIfAbsent(id, () => AudioPool.create(source: source, maxPlayers: 3));
    pool.then((p) => p.start()).then((stop) => _lastStop = stop).catchError((Object _) async => () async {});
  }

  void _playScreen(Source source, Duration from) {
    final previous = _screen;
    _screen = AudioPlayer()..setReleaseMode(ReleaseMode.release);
    previous?.dispose().catchError((Object _) {});
    _screen!.play(source, position: from).catchError((Object _) {});
  }

  /// "Reduzir movimento": só os últimos 700 ms do som.
  @override
  void cueFinal(String id) {
    if (!enabled || !has(id)) return;
    final ms = _durations[id]!;
    _playScreen(AssetSource(SoundCatalog.asset(id)), Duration(milliseconds: ms > 700 ? ms - 700 : 0));
  }

  /// 013: um som por ação — a transição corta o toque que acabou de começar.
  @override
  void stopLastTap() {
    _lastStop?.call().catchError((Object _) {});
    _lastStop = null;
  }

  @override
  void stop() {
    _screen?.stop().catchError((Object _) {});
  }
}
