import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_host.dart';
import 'admin_promotions_view_model.dart';

class AdminPromotionsView extends StatefulWidget {
  const AdminPromotionsView({super.key, required this.viewModel});
  final AdminPromotionsViewModel viewModel;

  @override
  State<AdminPromotionsView> createState() => _AdminPromotionsViewState();
}

class _AdminPromotionsViewState extends State<AdminPromotionsView> {
  AdminPromotionsViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InterScreenHost(
        controller: vm,
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) => Scaffold(
            appBar: TopBarComponent(viewModel: vm.topBar),
            body: AdminPage(
              children: [
                ActionButtonComponent(viewModel: vm.newButton),
                const SizedBox(height: AppSpacing.sm),
                ShortcutRowComponent(viewModel: vm.couponsRow),
                const AdminSectionTitle('Promoções'),
                Text(vm.bannerHint, style: AppTypography.caption.copyWith(color: context.colors.textSecondary)),
                const SizedBox(height: AppSpacing.xs),
                for (final r in vm.rows) ShortcutRowComponent(viewModel: r),
              ],
            ),
          ),
        ),
      );
}
