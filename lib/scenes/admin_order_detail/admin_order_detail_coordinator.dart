import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/app_navigator.dart';
import '../../app/session_expired.dart';

abstract interface class AdminOrderDetailCoordinator {
  void close();
  void showMessage(AppMessageViewModel message);
  void accessDenied();
  void sessionExpired();

  /// 028: escolher o entregador; devolve o id ou `null` (cancelou).
  Future<String?> chooseCourier(List<(String id, String label)> options);
}

class DefaultAdminOrderDetailCoordinator implements AdminOrderDetailCoordinator {
  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  Future<String?> chooseCourier(List<(String id, String label)> options) async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return null;
    return showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: const Text('Designar entregador'),
        children: [
          for (final o in options) SimpleDialogOption(onPressed: () => Navigator.of(dialog).pop(o.$1), child: Text(o.$2)),
          SimpleDialogOption(onPressed: () => Navigator.of(dialog).pop(), child: const Text('Voltar')),
        ],
      ),
    );
  }
}
