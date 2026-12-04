import 'dart:async';

import 'package:flutter/material.dart';

import 'error_catalog.dart';
import 'inter_screen_controller.dart';
import 'inter_screen_host.dart';
import '../safe_change_notifier.dart';

/// Inter telas que o ADM força na aba Demonstração (024, decisão do dono de 2026-12-04): aparecem
/// para todas as contas de cliente e entregador, nunca para o ADM. O código vem do servidor no
/// contador de notificações (`demoInterScreen`).
abstract final class ForcedInterScreens {
  /// Código do contrato, rótulo do botão do ADM e a inter tela da 004.
  static final all = <(String, String, InterScreenSpec)>[
    ('no_internet', 'Sem internet', ErrorCatalog.noInternet),
    ('server_down', 'Fora do ar', ErrorCatalog.entries['timeout']!),
    ('unexpected_error', 'Algo deu errado', ErrorCatalog.unexpectedError),
    ('product_unavailable', 'Café indisponível', ErrorCatalog.entries['product_unavailable']!),
    ('order_not_found', 'Pedido não encontrado', ErrorCatalog.entries['order_not_found']!),
    ('not_found', 'Página não encontrada', ErrorCatalog.entries['not_found']!),
  ];

  static InterScreenSpec? spec(String code) {
    for (final (c, _, s) in all) {
      if (c == code) return s;
    }
    return null;
  }
}

/// Mostra a inter tela forçada por cima do app inteiro. "Tentar novamente" ou a ação da tela
/// fecham e devolvem a pessoa à tela em que estava.
class ForcedInterScreenController extends ChangeNotifier with SafeChangeNotifier, InterScreenController {
  ForcedInterScreenController(Stream<String> codes) {
    _sub = codes.listen(show);
  }

  late final StreamSubscription<String> _sub;

  void show(String code) {
    final spec = ForcedInterScreens.spec(code);
    if (spec != null) forceInterScreen(spec);
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

class ForcedInterScreenHost extends StatefulWidget {
  const ForcedInterScreenHost({super.key, required this.codes, required this.child});
  final Stream<String> codes;
  final Widget child;

  @override
  State<ForcedInterScreenHost> createState() => _ForcedInterScreenHostState();
}

class _ForcedInterScreenHostState extends State<ForcedInterScreenHost> {
  late final controller = ForcedInterScreenController(widget.codes);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InterScreenHost(controller: controller, child: widget.child);
}
