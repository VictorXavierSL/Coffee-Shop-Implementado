import 'package:flutter/widgets.dart';

/// Assunto da tela no topo da pilha, para o aviso curto (020 FR-007).
enum ScreenKind { home, orderDetail, pix, orderRating, notifications, fullScreenAnimation, other }

@immutable
class ScreenSubject {
  const ScreenSubject(this.kind, [this.orderId]);
  final ScreenKind kind;
  final String? orderId;

  static const other = ScreenSubject(ScreenKind.other);
}

/// Sabe qual rota está no topo e o assunto que a tela dela declarou ([ScreenSubjectScope]).
/// Rotas sem assunto (diálogos, telas comuns) contam como [ScreenSubject.other].
class ScreenTracker extends NavigatorObserver {
  ScreenTracker._();
  static final ScreenTracker instance = ScreenTracker._();

  final _subjects = Expando<ScreenSubject>('subject');
  Route<dynamic>? _top;

  /// Muda quando a tela do topo muda (o aviso curto que esperava pode sair).
  final ValueNotifier<int> changes = ValueNotifier(0);

  ScreenSubject get current => (_top == null ? null : _subjects[_top!]) ?? ScreenSubject.other;

  void tag(Route<dynamic> route, ScreenSubject subject) {
    _subjects[route] = subject;
    if (identical(route, _top)) changes.value++;
  }

  void _setTop(Route<dynamic>? route) {
    _top = route;
    changes.value++;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _setTop(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _setTop(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (identical(route, _top)) _setTop(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (identical(oldRoute, _top)) _setTop(newRoute);
  }
}

/// Declara o assunto da tela (Home, detalhamento do pedido X, Pix do pedido X…).
class ScreenSubjectScope extends StatefulWidget {
  const ScreenSubjectScope({super.key, required this.subject, required this.child});

  final ScreenSubject subject;
  final Widget child;

  @override
  State<ScreenSubjectScope> createState() => _ScreenSubjectScopeState();
}

class _ScreenSubjectScopeState extends State<ScreenSubjectScope> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) ScreenTracker.instance.tag(route, widget.subject);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
