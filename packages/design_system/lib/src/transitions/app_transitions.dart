import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Transições entre telas (013, bônus): todas definidas aqui (FR-007), com a duração igual à do som
/// de transição (012 FR-014: 300 ms) e a versão de "reduzir movimento" (esmaecer de 120 ms).
enum AppTransition {
  push('push', 300),
  pop('pop', 300),
  tabFade('tab_fade', 220),
  sheetUp('sheet_up', 300),
  fadeScale('fade_scale', 300),
  productHero('product_hero', 300);

  const AppTransition(this.id, this.ms);
  final String id;
  final int ms;

  Duration get duration => Duration(milliseconds: ms);
}

abstract final class AppTransitions {
  /// Bônus (FR-009): `false` volta à navegação padrão do Flutter, sem quebrar nada.
  static bool enabled = true;

  static const reduced = Duration(milliseconds: 120);

  static bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Tema das páginas: entra pela direita e a anterior recua; no iOS fica o Cupertino (mesmo
  /// movimento, com o gesto de voltar acompanhando o dedo).
  static PageTransitionsTheme get pageTheme => const PageTransitionsTheme(builders: {
        TargetPlatform.android: AppPageTransitionsBuilder(),
        TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
        TargetPlatform.linux: AppPageTransitionsBuilder(),
        TargetPlatform.windows: AppPageTransitionsBuilder(),
        TargetPlatform.macOS: AppPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      });

  /// Esmaecer com leve aproximação (Login → Home, Launch → Home).
  static Widget fadeScale(BuildContext context, Animation<double> animation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    if (reduceMotion(context)) return FadeTransition(opacity: curved, child: child);
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(curved), child: child),
    );
  }

  /// Popups e janelas: sobem de baixo (o fundo escurece pela barreira do diálogo).
  static Widget sheetUp(BuildContext context, Animation<double> animation, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    if (reduceMotion(context)) return FadeTransition(opacity: curved, child: child);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(curved), child: child),
    );
  }
}

/// Avançar e voltar (`push`/`pop`): a nova entra pela direita; a anterior recua ~25% e escurece
/// de leve. Com "reduzir movimento", só esmaece.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppTransition.push.duration;

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    if (AppTransitions.reduceMotion(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final enter = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final leave = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-.25, 0)).animate(leave),
      child: DecoratedBoxTransition(
        decoration: DecorationTween(
          begin: const BoxDecoration(color: Color(0x00000000)),
          end: const BoxDecoration(color: Color(0x14000000)),
        ).animate(leave),
        position: DecorationPosition.foreground,
        child: SlideTransition(
          position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(enter),
          child: child,
        ),
      ),
    );
  }
}
