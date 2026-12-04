import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Transição da busca (031 R7): a barra sai do lugar na Home (`lift`) e chega ao topo (`arrive`)
/// em 380 ms, com a tela de busca aparecendo junto; voltar toca o mesmo caminho ao contrário.
/// Os tempos vêm da linha do tempo `search_bar_rise` do Design System (o som da onda 8 lê os
/// mesmos marcos). Com "reduzir movimento", a troca é direta. É exceção às transições da 013.
class SearchBarRiseRoute<T> extends PageRouteBuilder<T> {
  SearchBarRiseRoute({required Widget page, this.barRect})
      : super(
          settings: const RouteSettings(name: 'silent:search'), // 013: tem som próprio (012)
          transitionDuration: _timeline.duration,
          reverseTransitionDuration: _timeline.duration,
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, _, child) =>
              _build(context, animation, child, barRect),
        );

  /// Posição da barra na Home (`null` = só esmaece).
  final Rect? barRect;

  static final _timeline = StateAnimationId.searchBarRise.timeline;

  static Widget _build(BuildContext context, Animation<double> animation, Widget child, Rect? barRect) {
    if (MediaQuery.of(context).disableAnimations) return child;
    final rise = CurvedAnimation(
      parent: animation,
      curve: _timeline.intervalBetween('lift', 'arrive', curve: Curves.easeOutCubic),
    );
    final topInset = MediaQuery.paddingOf(context).top + AppSpacing.md;
    final distance = barRect == null ? 0.0 : (barRect.top - topInset).clamp(0.0, double.infinity);
    return AnimatedBuilder(
      animation: rise,
      builder: (context, child) => Opacity(
        opacity: rise.value,
        child: Transform.translate(offset: Offset(0, distance * (1 - rise.value)), child: child),
      ),
      child: child,
    );
  }
}
