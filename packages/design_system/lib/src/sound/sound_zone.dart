import 'package:flutter/widgets.dart';

import 'app_sounds.dart';

/// Diz de que local é a cena (012 FR-012). A Factory de cada cena envolve a View; os botões do
/// Design System tocam o seu tipo na família do [SoundZone] mais próximo.
class SoundZone extends InheritedWidget {
  const SoundZone({super.key, required this.local, required super.child});

  final SoundLocal local;

  /// Local da cena; sem zona (folhas e diálogos), o último local tocado.
  static SoundLocal localOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SoundZone>()?.local ?? AppSounds.lastLocal;

  @override
  bool updateShouldNotify(SoundZone oldWidget) => oldWidget.local != local;
}

extension TapSound on BuildContext {
  /// Toca o som de toque do [kind] no local desta cena.
  void tapSound(TapKind kind) => AppSounds.instance.tap(SoundZone.localOf(this), kind);
}

extension WithTapSound on BuildContext {
  /// A [action] com o som do [kind] antes; `null` continua `null` (botão desativado não toca).
  VoidCallback? withTapSound(TapKind kind, VoidCallback? action) => action == null
      ? null
      : () {
          tapSound(kind);
          action();
        };
}
