import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Navegação global usada pelos Coordinators.
///
/// Com a `navigatorKey`, o Coordinator navega sem precisar de um
/// `BuildContext` — por isso ele pode ser trocado por um fake nos testes.
abstract final class AppNavigator {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static NavigatorState get _nav => navigatorKey.currentState!;

  /// Abre uma tela e espera um resultado ao voltar (`push<bool>` etc.).
  /// [silent]: a tela tem som próprio (ex.: resultado do pagamento, 012) e a troca não toca o de
  /// transição (013).
  static Future<T?> push<T>(Widget screen, {bool silent = false}) => _nav.push<T>(_route<T>(screen, silent: silent));

  /// Abre uma rota com transição própria (ex.: a barra de busca que sobe, 031).
  static Future<T?> pushRoute<T>(Route<T> route) => _nav.push<T>(route);

  /// Troca a tela atual pela nova.
  static Future<void> replace(Widget screen) => _nav.pushReplacement(_route<void>(screen));

  /// Limpa a pilha e começa um novo fluxo (login → home, logout → login).
  /// 013: esmaecer com leve aproximação (`fade_scale`), sem som.
  static Future<void> resetTo(Widget screen) => _nav.pushAndRemoveUntil(_fadeRoute(screen), (_) => false);

  static void pop<T>([T? result]) => _nav.pop<T>(result);

  /// Volta à primeira tela da pilha (a Home): "Voltar ao cardápio" do resultado do pagamento.
  static void popToRoot() => _nav.popUntil((route) => route.isFirst);

  /// Pedidos de "Voltar ao cardápio": a Home ouve e mostra a aba Início (sem isso, voltava à
  /// aba que estava aberta antes, ex.: Favoritos).
  static final ValueNotifier<int> menuRequests = ValueNotifier(0);

  /// "Voltar ao cardápio" do resultado do pagamento: volta à Home, na aba Início.
  static void backToMenu() {
    popToRoot();
    menuRequests.value++;
  }

  /// Painel lateral do carrinho (007 US2): desliza da direita sobre um véu; tocar no véu fecha.
  /// Com "reduzir movimento", aparece sem deslizar. Devolve o resultado do `pop` (ex.: `true`
  /// para abrir o carrinho completo).
  static Future<T?> showCartPanel<T>(Widget panel) {
    final context = navigatorKey.currentContext!;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar a sacola',
      barrierColor: context.colors.scrim,
      transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => Align(
        alignment: Alignment.centerRight,
        child: FractionallySizedBox(
          widthFactor: MediaQuery.sizeOf(context).width < 600 ? 0.86 : 0.4,
          heightFactor: 1,
          child: panel,
        ),
      ),
      transitionBuilder: (_, animation, __, child) => SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }

  /// Pergunta de sim ou não (ex.: "Escolher outra forma de pagamento?", 015 US2). `true` só
  /// quando a pessoa confirma; fechar o diálogo conta como não.
  static Future<bool> confirm({
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Agora não',
  }) async {
    final context = navigatorKey.currentContext;
    if (context == null) return false;
    final answer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(cancelLabel)),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(confirmLabel)),
        ],
      ),
    );
    return answer ?? false;
  }

  /// Helper `showAppMessage`: SnackBar a partir de qualquer Coordinator.
  static void showAppMessage(AppMessageViewModel message) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    AppMessageComponent.show(context, message);
  }

  /// Prefixo das rotas sem som de transição (013).
  static const silentPrefix = 'silent:';

  static Route<T> _route<T>(Widget screen, {bool silent = false}) => MaterialPageRoute<T>(
        builder: (_) => screen,
        settings: silent ? const RouteSettings(name: '${silentPrefix}screen') : null,
      );

  static Route<void> _fadeRoute(Widget screen) {
    if (!AppTransitions.enabled) return _route<void>(screen, silent: true);
    return PageRouteBuilder<void>(
      settings: const RouteSettings(name: '${silentPrefix}reset'),
      transitionDuration: AppTransition.fadeScale.duration,
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (context, animation, _, child) => AppTransitions.fadeScale(context, animation, child),
    );
  }
}
