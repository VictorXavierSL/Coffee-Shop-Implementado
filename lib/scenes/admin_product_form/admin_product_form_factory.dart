import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_dependencies.dart';
import 'admin_product_form_coordinator.dart';
import 'admin_product_form_server.dart';
import 'admin_product_form_view.dart';
import 'admin_product_form_view_model.dart';

abstract final class AdminProductFormFactory {
  /// [productId] nulo = novo produto.
  static Widget make({String? productId}) => SoundZone(
      local: SoundLocal.adm,
      child: AdminProductFormView(
        viewModel: AdminProductFormViewModel(
          productId: productId,
          server: DefaultAdminProductFormServer(operation: AppDependencies.instance.adminOperationRepository),
          coordinator: DefaultAdminProductFormCoordinator(),
        ),
      ));
}
