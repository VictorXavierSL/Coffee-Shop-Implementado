import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../app_navigator.dart';

/// 013 (bônus): toca o som `transition` nas trocas de tela, pelo contrato
/// `specs/013-transicoes-telas/contracts/transitions.md`:
/// - avançar, voltar e trocar (`push`, `pop`, `replace`) de páginas;
/// - abrir janelas e folhas que sobem de baixo (`sheet_up`);
/// - nada na primeira tela, nas rotas `silent:` (têm som próprio ou esmaecem, como o `resetTo`),
///   nos menus suspensos nem nas abas.
///
/// "Um som por ação": o `AppSounds.transition` corta o toque do botão que acabou de tocar.
class TransitionSoundObserver extends NavigatorObserver {
  TransitionSoundObserver({AppSounds Function()? sounds}) : _sounds = sounds ?? (() => AppSounds.instance);

  final AppSounds Function() _sounds;

  static bool _silent(Route<dynamic> route) => route.settings.name?.startsWith(AppNavigator.silentPrefix) ?? false;

  static bool _plays(Route<dynamic> route, {required bool opening}) {
    if (_silent(route)) return false;
    if (route is PageRoute) return true;
    return opening && (route is RawDialogRoute || route is ModalBottomSheetRoute);
  }

  void _play() {
    if (AppTransitions.enabled) _sounds().transition();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null && _plays(route, opening: true)) _play();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null && _plays(route, opening: false)) _play();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null && oldRoute != null && _plays(newRoute, opening: true)) _play();
  }
}
