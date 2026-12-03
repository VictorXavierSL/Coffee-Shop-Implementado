import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_navigator.dart';

abstract interface class PasswordRecoveryCoordinator {
  /// Volta à tela de senha/login com a mensagem de sucesso.
  void done(String message);
  void back();
  Future<void> showDemoMessage(DemoMessage? message);
}

class DefaultPasswordRecoveryCoordinator implements PasswordRecoveryCoordinator {
  @override
  void done(String message) => AppNavigator.pop<String>(message);

  @override
  void back() => AppNavigator.pop<String>();

  @override
  Future<void> showDemoMessage(DemoMessage? message) async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) {
        final c = context.colors;
        return AlertDialog(
          title: Text('📬 Caixa de demonstração', style: AppTypography.headline.copyWith(color: c.textPrimary)),
          content: Text(
            message == null
                ? 'Nenhum e-mail ainda. Peça o código e abra de novo.'
                : '${message.subject}\n\n${message.body}',
            style: AppTypography.body.copyWith(color: c.textBody),
          ),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fechar'))],
        );
      },
    );
  }
}
