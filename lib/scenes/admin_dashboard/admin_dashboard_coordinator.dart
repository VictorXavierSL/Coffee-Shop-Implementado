import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/app_navigator.dart';
import '../admin_regions/admin_regions_factory.dart';
import '../admin_status/admin_status_factory.dart';

abstract interface class AdminDashboardCoordinator implements AdminSceneCoordinator {
  /// Intervalo personalizado (até 1 ano). `null` = cancelou.
  Future<DateTimeRange?> pickRange({DateTimeRange? initial});
  void openRegions(DashboardPeriod period);
  void openStatus();
}

class DefaultAdminDashboardCoordinator with DefaultAdminSceneCoordinator implements AdminDashboardCoordinator {
  @override
  Future<DateTimeRange?> pickRange({DateTimeRange? initial}) {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return Future.value();
    final now = DateTime.now();
    return showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: initial,
      helpText: 'Escolha o intervalo (até 1 ano)',
      saveText: 'Ver',
    );
  }

  @override
  void openRegions(DashboardPeriod period) => AppNavigator.push<void>(AdminRegionsFactory.make(period: period));

  @override
  void openStatus() => AppNavigator.push<void>(AdminStatusFactory.make());
}
