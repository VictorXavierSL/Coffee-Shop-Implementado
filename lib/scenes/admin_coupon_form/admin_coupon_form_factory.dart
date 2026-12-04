import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_coupon_form_coordinator.dart';
import 'admin_coupon_form_server.dart';
import 'admin_coupon_form_view.dart';
import 'admin_coupon_form_view_model.dart';

abstract final class AdminCouponFormFactory {
  /// [couponId] nulo = novo cupom.
  static Widget make({String? couponId}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminCouponFormView(
        viewModel: AdminCouponFormViewModel(
          couponId: couponId,
          server: DefaultAdminCouponFormServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminCouponFormCoordinator(),
        ),
      ));
}
