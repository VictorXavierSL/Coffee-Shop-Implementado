import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'inter_screen_controller.dart';

/// Mostra a inter tela atual da cena (loading em tela inteira, sem internet, fora do ar, não
/// encontrado, erro) por cima do conteúdo, com as telas da 003 (spec 004 T008).
///
/// Erros de campo e avisos continuam com a View da cena. Enquanto a inter tela está visível, o
/// conteúdo de baixo não recebe toques.
class InterScreenHost extends StatelessWidget {
  const InterScreenHost(
      {super.key,
      required this.controller,
      required this.child,
      this.background});

  final InterScreenController controller;
  final Widget child;

  /// Fundo da inter tela (padrão: o fundo do tema).
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.interScreenState;
        return Stack(
          fit: StackFit.expand,
          children: [
            AbsorbPointer(absorbing: state != null, child: child),
            if (state != null)
              Positioned.fill(
                child: Material(
                  color: background ?? context.colors.background,
                  child: StateViewComponent(viewModel: state),
                ),
              ),
          ],
        );
      },
    );
  }
}
