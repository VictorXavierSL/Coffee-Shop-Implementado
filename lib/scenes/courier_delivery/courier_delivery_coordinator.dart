import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';

abstract interface class CourierDeliveryCoordinator implements AdminSceneCoordinator {
  /// Folha "Como foi na porta?"; devolve a opção escolhida ou `null`.
  Future<String?> chooseOutcome(OutcomeSheetViewModel Function(void Function(String) pick) build);
}

class DefaultCourierDeliveryCoordinator with DefaultAdminSceneCoordinator implements CourierDeliveryCoordinator {
  @override
  Future<String?> chooseOutcome(OutcomeSheetViewModel Function(void Function(String) pick) build) async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return null;
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: OutcomeSheetComponent(viewModel: build((option) => Navigator.of(sheet).pop(option))),
      ),
    );
  }
}
